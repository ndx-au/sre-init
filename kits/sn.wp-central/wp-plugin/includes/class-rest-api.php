<?php
if (!defined('ABSPATH')) {
    exit;
}

class SN_WP_Rest_API {
    private static $instance = null;
    const NAMESPACE = 'sn-wp/v1';
    const EDGE_TABLE_VERSION = '1.0.0';
    const EDGE_TABLE_VERSION_KEY = 'sn_wp_edge_nodes_version';

    public static function instance() {
        if (self::$instance === null) {
            self::$instance = new self();
        }
        return self::$instance;
    }

    public function register_hooks() {
        $this->maybe_create_edge_table();
        add_action('rest_api_init', [$this, 'register_routes']);
        add_action('admin_init', function () {
            register_setting('sn_wp_settings', 'sn_wp_webhook_secret', [
                'type'              => 'string',
                'sanitize_callback' => 'sanitize_text_field',
                'default'           => '',
            ]);
        });
    }

    private function maybe_create_edge_table() {
        $installed = get_option(self::EDGE_TABLE_VERSION_KEY, '');
        if ($installed === self::EDGE_TABLE_VERSION) {
            return;
        }

        global $wpdb;
        $table = $wpdb->prefix . 'sn_wp_edge_nodes';
        $charset = $wpdb->get_charset_collate();

        $sql = "CREATE TABLE {$table} (
            node_id VARCHAR(64) NOT NULL,
            callback_url VARCHAR(500) NOT NULL,
            lease_until DATETIME NOT NULL,
            last_seen_at DATETIME NOT NULL,
            last_ack_seq BIGINT UNSIGNED DEFAULT 0,
            region VARCHAR(50) DEFAULT '',
            role VARCHAR(30) DEFAULT 'edge',
            capabilities JSON DEFAULT NULL,
            tombstoned_at DATETIME DEFAULT NULL,
            PRIMARY KEY (node_id),
            INDEX idx_lease (lease_until)
        ) {$charset};";

        require_once ABSPATH . 'wp-admin/includes/upgrade.php';
        dbDelta($sql);
        update_option(self::EDGE_TABLE_VERSION_KEY, self::EDGE_TABLE_VERSION);
    }

    public function register_routes() {
        register_rest_route(self::NAMESPACE, '/events', [
            'methods'             => 'GET',
            'callback'            => [$this, 'handle_events'],
            'permission_callback' => [$this, 'check_api_permission'],
            'args' => [
                'since_seq' => ['type' => 'integer', 'default' => 0, 'minimum' => 0],
                'limit'     => ['type' => 'integer', 'default' => 100, 'minimum' => 1, 'maximum' => 1000],
            ],
        ]);

        register_rest_route(self::NAMESPACE, '/edge/register', [
            'methods'             => 'POST',
            'callback'            => [$this, 'handle_register'],
            'permission_callback' => [$this, 'check_api_permission'],
        ]);

        register_rest_route(self::NAMESPACE, '/edge/heartbeat', [
            'methods'             => 'POST',
            'callback'            => [$this, 'handle_heartbeat'],
            'permission_callback' => [$this, 'check_api_permission'],
        ]);

        register_rest_route(self::NAMESPACE, '/status', [
            'methods'             => 'GET',
            'callback'            => [$this, 'handle_status'],
            'permission_callback' => '__return_true',
        ]);
    }

    public function check_api_permission($request) {
        return current_user_can('edit_posts');
    }

    public function handle_events($request) {
        global $wpdb;
        $table    = $wpdb->prefix . 'sn_wp_events';
        $since    = intval($request->get_param('since_seq'));
        $limit    = intval($request->get_param('limit'));

        $rows = $wpdb->get_results($wpdb->prepare(
            "SELECT * FROM {$table} WHERE seq > %d ORDER BY seq ASC LIMIT %d",
            $since,
            $limit
        ), ARRAY_A);

        $max_seq = $wpdb->get_var("SELECT COALESCE(MAX(seq), 0) FROM {$table}");

        return rest_ensure_response([
            'ok'      => true,
            'events'  => array_map([$this, 'format_event'], $rows ?: []),
            'max_seq' => intval($max_seq),
            'has_more' => count($rows ?: []) === $limit,
        ]);
    }

    private function format_event($row) {
        return [
            'event_id'          => intval($row['id']),
            'seq'               => intval($row['seq']),
            'event_type'        => $row['event_type'],
            'entity_type'       => $row['entity_type'],
            'entity_id'         => intval($row['entity_id']),
            'parent_entity_id'  => $row['parent_entity_id'] ? intval($row['parent_entity_id']) : null,
            'slug'              => $row['slug'],
            'old_slug'          => $row['old_slug'],
            'status'            => $row['status'],
            'modified_gmt'      => $row['modified_gmt'],
            'payload'           => $row['payload'] ? json_decode($row['payload'], true) : null,
        ];
    }

    public function handle_register($request) {
        global $wpdb;
        $table = $wpdb->prefix . 'sn_wp_edge_nodes';
        $body  = $request->get_json_params();

        $node_id      = sanitize_text_field($body['node_id'] ?? '');
        $callback_url = esc_url_raw($body['callback_url'] ?? '');
        $lease_ttl    = intval($body['lease_ttl_sec'] ?? 3600);
        $region       = sanitize_text_field($body['region'] ?? '');
        $role         = sanitize_text_field($body['role'] ?? 'edge');
        $capabilities = $body['capabilities'] ?? null;
        $last_ack_seq = intval($body['last_ack_seq'] ?? 0);

        if (empty($node_id) || empty($callback_url)) {
            return rest_ensure_response(['ok' => false, 'err' => 'INVALID', 'msg' => 'node_id and callback_url are required']);
        }

        if ($lease_ttl < 60 || $lease_ttl > 86400) {
            $lease_ttl = 3600;
        }

        $now = current_time('mysql', true);
        $lease_until = gmdate('Y-m-d H:i:s', time() + $lease_ttl);

        $wpdb->replace($table, [
            'node_id'       => $node_id,
            'callback_url'  => $callback_url,
            'lease_until'   => $lease_until,
            'last_seen_at'  => $now,
            'last_ack_seq'  => $last_ack_seq,
            'region'        => $region,
            'role'          => $role,
            'capabilities'  => $capabilities ? wp_json_encode($capabilities) : null,
            'tombstoned_at' => null,
        ]);

        return rest_ensure_response([
            'ok'          => true,
            'node_id'     => $node_id,
            'lease_until' => $lease_until,
        ]);
    }

    public function handle_heartbeat($request) {
        global $wpdb;
        $table = $wpdb->prefix . 'sn_wp_edge_nodes';
        $body  = $request->get_json_params();

        $node_id      = sanitize_text_field($body['node_id'] ?? '');
        $last_ack_seq = intval($body['last_ack_seq'] ?? 0);
        $lease_ttl    = intval($body['lease_ttl_sec'] ?? 3600);

        if (empty($node_id)) {
            return rest_ensure_response(['ok' => false, 'err' => 'INVALID', 'msg' => 'node_id is required']);
        }

        $existing = $wpdb->get_row($wpdb->prepare(
            "SELECT * FROM {$table} WHERE node_id = %s", $node_id
        ));

        if (!$existing) {
            return rest_ensure_response(['ok' => false, 'err' => 'NOT_FOUND', 'msg' => 'node not registered']);
        }

        $now = current_time('mysql', true);
        $lease_until = gmdate('Y-m-d H:i:s', time() + $lease_ttl);

        $wpdb->update($table, [
            'last_seen_at'  => $now,
            'last_ack_seq'  => $last_ack_seq,
            'lease_until'   => $lease_until,
            'tombstoned_at' => null,
        ], ['node_id' => $node_id]);

        return rest_ensure_response([
            'ok'          => true,
            'node_id'     => $node_id,
            'lease_until' => $lease_until,
        ]);
    }

    public function handle_status($request) {
        global $wpdb;
        $events_table = $wpdb->prefix . 'sn_wp_events';
        $nodes_table  = $wpdb->prefix . 'sn_wp_edge_nodes';

        $event_count = intval($wpdb->get_var("SELECT COUNT(*) FROM {$events_table}"));
        $max_seq     = intval($wpdb->get_var("SELECT COALESCE(MAX(seq), 0) FROM {$events_table}"));
        $now         = current_time('mysql', true);
        $active      = intval($wpdb->get_var($wpdb->prepare(
            "SELECT COUNT(*) FROM {$nodes_table} WHERE lease_until > %s AND tombstoned_at IS NULL",
            $now
        )));

        return rest_ensure_response([
            'ok'              => true,
            'version'         => SN_WP_VERSION,
            'event_count'     => $event_count,
            'max_seq'         => $max_seq,
            'active_nodes'    => $active,
        ]);
    }
}
