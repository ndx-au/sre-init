<?php
if (!defined('ABSPATH')) {
    exit;
}

class SN_WP_Webhook {
    private static $instance = null;

    public static function instance() {
        if (self::$instance === null) {
            self::$instance = new self();
        }
        return self::$instance;
    }

    public function register_hooks() {
        // Fire webhook delivery after change tracker records an event
        add_action('sn_wp_event_recorded', [$this, 'deliver_to_active_nodes'], 10, 2);
    }

    /**
     * Deliver an event to all active (non-expired, non-tombstoned) edge nodes.
     */
    public function deliver_to_active_nodes($event_row, $event_id) {
        // Use the same persisted identifier as the REST replay feed.
        if (intval($event_id) < 1) {
            return;
        }
        $event_row['event_id'] = intval($event_id);

        $nodes = $this->get_active_nodes();
        if (empty($nodes)) {
            return;
        }

        $payload = wp_json_encode($event_row);
        $secret = get_option('sn_wp_webhook_secret', '');

        if (empty($secret)) {
            // No secret configured — skip delivery but log
            error_log('[sn-wp] Webhook delivery skipped: no sn_wp_webhook_secret configured');
            return;
        }

        $signature = hash_hmac('sha256', $payload, $secret);

        foreach ($nodes as $node) {
            $this->deliver_to_node($node, $payload, $signature);
        }
    }

    /**
     * Get all edge nodes with active (non-expired) leases.
     */
    private function get_active_nodes() {
        global $wpdb;
        $table = $wpdb->prefix . 'sn_wp_edge_nodes';
        $now = current_time('mysql', true);

        return $wpdb->get_results($wpdb->prepare(
            "SELECT node_id, callback_url FROM {$table} WHERE lease_until > %s AND tombstoned_at IS NULL",
            $now
        ), ARRAY_A);
    }

    /**
     * POST the signed payload to a single edge node's callback URL.
     * Non-blocking: uses wp_remote_post with a short timeout.
     * Failures are logged but do not block the WordPress request.
     */
    private function deliver_to_node($node, $payload, $signature) {
        $callback_url = $node['callback_url'];
        if (empty($callback_url)) {
            return;
        }

        $response = wp_remote_post($callback_url, [
            'body'    => $payload,
            'headers' => [
                'Content-Type'   => 'application/json',
                'X-SN-Signature' => $signature,
                'X-SN-Node-ID'   => $node['node_id'] ?? '',
            ],
            'timeout'   => 5,
            'blocking'  => false,  // Fire-and-forget
            'sslverify' => false,  // Edge nodes may use self-signed certs
        ]);

        if (is_wp_error($response)) {
            error_log(sprintf(
                '[sn-wp] Webhook delivery failed to %s: %s',
                $callback_url,
                $response->get_error_message()
            ));
        }
    }
}
