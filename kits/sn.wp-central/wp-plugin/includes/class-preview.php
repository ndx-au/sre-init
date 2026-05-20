<?php
if (!defined('ABSPATH')) {
    exit;
}

class SN_WP_Preview {
    private static $instance = null;

    public static function instance() {
        if (self::$instance === null) {
            self::$instance = new self();
        }
        return self::$instance;
    }

    public function register_hooks() {
        add_filter('preview_post_link', [$this, 'rewrite_preview_url'], 10, 2);
        add_action('admin_init', [$this, 'register_settings']);
    }

    public function register_settings() {
        register_setting('sn_wp_settings', 'sn_wp_preview_url', [
            'type'              => 'string',
            'sanitize_callback' => 'esc_url_raw',
            'default'           => '',
        ]);
    }

    public function rewrite_preview_url($link, $post) {
        $preview_base = get_option('sn_wp_preview_url', '');
        if (empty($preview_base)) {
            return $link;
        }

        $preview_base = rtrim($preview_base, '/');
        $nonce = wp_create_nonce('sn_wp_preview_' . $post->ID);

        return sprintf(
            '%s/kt/sn/wp-preview/pg/preview?p=%d&preview=true&nonce=%s',
            $preview_base,
            $post->ID,
            $nonce
        );
    }
}
