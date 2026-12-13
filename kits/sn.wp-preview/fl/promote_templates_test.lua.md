# promote_templates tests

Checks the manual promotion instructions and the three permitted content directories.

Run the kit suite in a disposable Sentinel project using `sentinel sre test sn.wp-preview -p .`.

Copy directory contents with `cp -R source/.` into each dispatch directory to avoid nesting assets on repeat promotion. Stop on a failed copy.
