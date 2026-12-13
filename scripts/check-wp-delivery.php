<?php
// Run with PHP CLI. Stub the WordPress hooks and store without starting WordPress.
define('ABSPATH', 'fixture');
define('ARRAY_A', true);

class FixtureStore {
    public $prefix = 'wp_';
    public $insert_id = 31;
    public $success = true;

    public function get_var($query) { return 2; }
    public function insert($table, $row) { return $this->success; }
    public function prepare($query, $time) { return $query; }
    public function get_results($query, $mode) { return [['callback_url' => 'fixture']]; }
}

$wpdb = new FixtureStore;
$events = [];

function get_post($id) { return (object) ['post_name' => 'fixture', 'post_parent' => 0]; }
function current_time($format, $gmt) { return 'now'; }
function get_option($key, $default) { return 'fixture'; }
function wp_json_encode($data) { return json_encode($data); }
function wp_remote_post($url, $request) {
    global $events;
    $events[] = json_decode($request['body'], true);
}
function is_wp_error($response) { return false; }
function do_action($action, $row, $id) {
    SN_WP_Webhook::instance()->deliver_to_active_nodes($row, $id);
}

require __DIR__ . '/../kits/sn.wp-central/wp-plugin/includes/class-change-tracker.php';
require __DIR__ . '/../kits/sn.wp-central/wp-plugin/includes/class-webhook.php';

$tracker = SN_WP_Change_Tracker::instance();
$tracker->on_media_deleted(22);
$wpdb->success = false;
$tracker->on_media_deleted(23);
SN_WP_Webhook::instance()->deliver_to_active_nodes(['seq' => 3], 0);
if (count($events) !== 1 || $events[0]['event_id'] !== 31 || $events[0]['seq'] !== 3) {
    throw new RuntimeException('Webhook delivery does not match persisted events');
}
echo "One webhook for persisted ID 31, sequence 3. Failed and zero-ID inserts suppressed.\n";
