# The table shown over UART comes directly from the measured GNU assembly.
/^measure[A-Z]+:$/ {
    name = substr($0, 8, length($0)-8)
    print "static const char listing_" name "[] ="
    line = ""
    next
}
/^stop[A-Z]+:$/ {
    print "    \"  " line "\\r\\n\";"
    name = ""
    next
}
name && NF {
    label = ($1 ~ /:$/)
    part = label ? $1 : toupper($1) (NF > 1 ? " " $2 : "")
    if (line && (label || length(line)+length(part)>70)) {
        print "    \"  " line "\\r\\n\""
        line = ""
    }
    line = line (line == "" ? "" : (line ~ /:$/ ? " " : "  |  ")) part
}
