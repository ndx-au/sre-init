<?php
/**
 * Plugin Name: Sentinel WP Integration
 * Description: Lightweight integration between WordPress and Sentinel harness.
 * Version: 1.0.0
 * Author: Sentinel
 *
 * Must-use plugin — loaded automatically by WordPress.
 * Provides: change tracking, REST API for edge sync, preview URL rewriting.
 */

if (!defined('ABSPATH')) {
    exit;
}

define('SN_WP_VERSION', '1.0.0');
define('SN_WP_DIR', __DIR__);

require_once SN_WP_DIR . '/includes/class-change-tracker.php';
require_once SN_WP_DIR . '/includes/class-rest-api.php';
require_once SN_WP_DIR . '/includes/class-preview.php';
require_once SN_WP_DIR . '/includes/class-webhook.php';

// Bootstrap on init
add_action('init', function () {
    SN_WP_Change_Tracker::instance()->register_hooks();
    SN_WP_Rest_API::instance()->register_hooks();
    SN_WP_Preview::instance()->register_hooks();
    SN_WP_Webhook::instance()->register_hooks();
});
