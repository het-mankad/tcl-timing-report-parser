# Step 1: Read the entire timing report file into a single string
# Opens the file in read mode, reads all content, then closes the file handle 
proc read_report {filename} {
    set fileHandle [open $filename r]
    set content [read $fileHandle]
    close $fileHandle
    return $content
}
set report_data [read_report "timing_report.txt"]

# Step 2: Split the report into individual path blocks
# Blank lines (\n\n) separate each block, but TCL's split treats every 
# character in the separator string individually — so we first replace 
# "\n\n" with a unique placeholder (\v), then split on that single character
proc split_b {n} {
    set block [split [string map {"\n\n" "\v"} $n] "\v"]
    return $block
}
set split_blocks [split_b $report_data]

# Step 3: Extract Slack, Startpoint, Endpoint, Path Group, and Status 
# from one path block using regex
# Returns: {slack startpoint endpoint pathgroup status}
proc fields {no} {
    regexp {Slack: (-?[0-9]+\.([0-9]+))} "$no" a b
    regexp {Startpoint: (\w+)} "$no" c d
    regexp {Endpoint: (\w+)} $no e f
    regexp {Path Group: (\w+)} "$no" g h
    regexp {Status: (\w+)} "$no" i j
    return [list $b $d $f $h $j]
}
# Build 5 parallel lists (one per field) by extracting fields from every block.
# Index i in any list corresponds to the same path across all 5 lists.
foreach index $split_blocks {
    set block [fields $index]
    lappend slack_values [lindex $block 0]
    lappend startpoint_values [lindex $block 1]
    lappend endpoint_values [lindex $block 2]
    lappend clk_values [lindex $block 3]
    lappend status_values [lindex $block 4]
}

# Step 4: Generate the summary report

# 4a: Count MET vs VIOLATED paths, and collect violated path details for later display
puts "Total Paths : [llength $startpoint_values]"
set met_count 0
set violated_count 0
for {set i 0} {$i<[llength $status_values]} {incr i} {
    if {[lindex $status_values $i] == "MET"} {
        incr met_count
    } else {
        incr violated_count
        lappend violated_lines "Violated paths : [lindex $startpoint_values $i] - [lindex $endpoint_values $i] | SLack : [lindex $slack_values $i]"
            }
}
# 4b: Print summary counts, followed by details of every violated path
puts "Paths MET : $met_count"
puts "Paths Violated : $violated_count"
foreach line $violated_lines {
    puts $line
}

# 4c: Find the worst (most negative) slack and its corresponding path,
# by tracking the minimum value and its index across slack_values
set worst_slack [lindex $slack_values 0]
for {set i 0} {$i < [llength $slack_values]} {incr i} {
    if {$worst_slack > [lindex $slack_values $i]} {
        set worst_slack [lindex $slack_values $i]
        set index_worstslack $i
    }
}
puts "Worst Slack: $worst_slack ([lindex $startpoint_values $index_worstslack] - [lindex $endpoint_values $index_worstslack])"