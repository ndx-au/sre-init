<?php
/**
 * Plugin Name: Sentinel WP Integration Loader
 * Description: Load the read-only Sentinel WP directory from the mu-plugins root.
 */
if (defined('ABSPATH')) {
    require_once __DIR__ . '/sn-wp/sn-wp.php';
}
