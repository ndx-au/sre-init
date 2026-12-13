<?php
if (!defined('ABSPATH')) {
    exit;
}

class SN_WP_Change_Tracker {
    private static $instance = null;
    const TABLE_VERSION = '1.0.0';
    const TABLE_VERSION_KEY = 'sn_wp_events_version';

    public static function instance() {
        if (self::$instance === null) {
            self::$instance = new self();
        }
        return self::$instance;
    }

    public function register_hooks() {
        $this->maybe_create_table();

        add_action('transition_post_status', [$this, 'on_post_status_change'], 10, 3);
        add_action('delete_post', [$this, 'on_post_delete'], 10, 2);
        add_action('edited_term', [$this, 'on_term_edited'], 10, 3);
        add_action('delete_term', [$this, 'on_term_deleted'], 10, 5);
        add_action('add_attachment', [$this, 'on_media_added']);
        add_action('edit_attachment', [$this, 'on_media_updated']);
        add_action('delete_attachment', [$this, 'on_media_deleted']);
    }

    private function maybe_create_table() {
        $installed = get_option(self::TABLE_VERSION_KEY, '');
        if ($installed === self::TABLE_VERSION) {
            return;
        }

        global $wpdb;
        $table = $wpdb->prefix . 'sn_wp_events';
        $charset = $wpdb->get_charset_collate();

        $sql = "CREATE TABLE {$table} (
            id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
            seq BIGINT UNSIGNED NOT NULL UNIQUE,
            event_type VARCHAR(50) NOT NULL,
            entity_type VARCHAR(30) NOT NULL,
            entity_id BIGINT UNSIGNED NOT NULL,
            parent_entity_id BIGINT UNSIGNED DEFAULT NULL,
            slug VARCHAR(200) DEFAULT '',
            old_slug VARCHAR(200) DEFAULT '',
            status VARCHAR(20) DEFAULT '',
            modified_gmt DATETIME NOT NULL,
            payload JSON DEFAULT NULL,
            created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
            INDEX idx_seq (seq),
            INDEX idx_entity (entity_type, entity_id)
        ) {$charset};";

        require_once ABSPATH . 'wp-admin/includes/upgrade.php';
        dbDelta($sql);
        update_option(self::TABLE_VERSION_KEY, self::TABLE_VERSION);
    }

    private function next_seq() {
        global $wpdb;
        $table = $wpdb->prefix . 'sn_wp_events';
        $max = $wpdb->get_var("SELECT COALESCE(MAX(seq), 0) FROM {$table}");
        return intval($max) + 1;
    }

    private function record_event($event_type, $entity_type, $entity_id, $extra = []) {
        global $wpdb;
        $table = $wpdb->prefix . 'sn_wp_events';

        $row = array_merge([
            'seq'          => $this->next_seq(),
            'event_type'   => $event_type,
            'entity_type'  => $entity_type,
            'entity_id'    => $entity_id,
            'modified_gmt' => current_time('mysql', true),
            'created_at'   => current_time('mysql', true),
        ], $extra);

        if (isset($row['payload']) && is_array($row['payload'])) {
            $row['payload'] = wp_json_encode($row['payload']);
        }

        if ($wpdb->insert($table, $row) === false) {
            error_log('[sn-wp] Event insert failed, delivery suppressed');
            return;
        }

        do_action('sn_wp_event_recorded', $row, $wpdb->insert_id);
    }

    public function on_post_status_change($new_status, $old_status, $post) {
        if (wp_is_post_revision($post) || wp_is_post_autosave($post)) {
            return;
        }

        $supported = ['post', 'page'];
        if (!in_array($post->post_type, $supported, true)) {
            return;
        }

        $event_map = [
            'publish' => 'published',
            'trash'   => 'trashed',
            'draft'   => ($old_status === 'trash') ? 'restored' : 'updated',
        ];

        $event_type = 'post_' . ($event_map[$new_status] ?? 'updated');

        $this->record_event($event_type, $post->post_type, $post->ID, [
            'slug'     => $post->post_name,
            'old_slug' => ($old_status !== $new_status) ? get_post_meta($post->ID, '_wp_old_slug', true) : '',
            'status'   => $new_status,
            'payload'  => [
                'old_status' => $old_status,
                'new_status' => $new_status,
                'post_type'  => $post->post_type,
            ],
        ]);
    }

    public function on_post_delete($post_id, $post) {
        if (!$post || wp_is_post_revision($post)) {
            return;
        }
        $supported = ['post', 'page'];
        if (!in_array($post->post_type, $supported, true)) {
            return;
        }
        $this->record_event('post_deleted', $post->post_type, $post_id, [
            'slug'   => $post->post_name,
            'status' => 'deleted',
        ]);
    }

    public function on_term_edited($term_id, $tt_id, $taxonomy) {
        $supported = ['category', 'post_tag'];
        if (!in_array($taxonomy, $supported, true)) {
            return;
        }
        $term = get_term($term_id, $taxonomy);
        if (!$term || is_wp_error($term)) {
            return;
        }
        $this->record_event('term_updated', $taxonomy, $term_id, [
            'slug'    => $term->slug,
            'payload' => ['taxonomy' => $taxonomy, 'name' => $term->name],
        ]);
    }

    public function on_term_deleted($term_id, $tt_id, $taxonomy, $deleted_term, $object_ids) {
        $supported = ['category', 'post_tag'];
        if (!in_array($taxonomy, $supported, true)) {
            return;
        }
        $this->record_event('term_deleted', $taxonomy, $term_id, [
            'slug'   => is_object($deleted_term) ? $deleted_term->slug : '',
            'status' => 'deleted',
        ]);
    }

    public function on_media_added($post_id) {
        $post = get_post($post_id);
        if (!$post) {
            return;
        }
        $this->record_event('media_added', 'attachment', $post_id, [
            'slug'              => $post->post_name,
            'parent_entity_id'  => $post->post_parent ?: null,
        ]);
    }

    public function on_media_updated($post_id) {
        $post = get_post($post_id);
        if (!$post) {
            return;
        }
        $this->record_event('media_updated', 'attachment', $post_id, [
            'slug'              => $post->post_name,
            'parent_entity_id'  => $post->post_parent ?: null,
        ]);
    }

    public function on_media_deleted($post_id) {
        $post = get_post($post_id);
        if (!$post) {
            return;
        }
        $this->record_event('media_deleted', 'attachment', $post_id, [
            'slug'              => $post->post_name,
            'status'            => 'deleted',
            'parent_entity_id'  => $post->post_parent ?: null,
        ]);
    }
}
