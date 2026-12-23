# Create a sample web server access log for practicing Unix/Bash
# commands, data processing, parsing, and input validation.
#
# This is simulated data. No actual web server is running,
# and no real network requests are being made.


# BREAKDOWN OF THE COMMAND:
#
# cat
#   Reads input and writes it to standard output (normally the terminal).
#
# <<
#   Introduces a "here-document" (also called a heredoc).
#   A heredoc allows us to provide multiple lines of text as input
#   directly within a shell command.
#
# 'EOF'
#   Specifies the delimiter that marks the end of the input.
#   EOF stands for End of File, but it is not a reserved word here.
#   We could use another delimiter, such as END or BANANA,
#   as long as the opening and closing delimiters match.
#
#   The single quotes prevent Bash from interpreting the contents.
#   For example, $USER would remain the literal text "$USER"
#   instead of being replaced with the current user's username.
#
# >
#   Redirects standard output from the terminal into a file.
#   If the file does not exist, it is created.
#   If the file already exists, its contents are overwritten.
#
#   Alternatively, >> would append to the existing file.
#
# sample.log
#   The name of the file being created in the current working directory.


# STRUCTURE OF THE LOG DATA:
#
# Each valid line contains six space-separated fields:
#
# 1. Timestamp
#    When the request occurred.
#    Example: 2025-02-01T10:00:01Z
#    T separates the date from the time.
#    Z indicates UTC (Coordinated Universal Time).
#
# 2. IP address
#    The address of the client making the request.
#    Example: 10.0.0.1
#
# 3. HTTP method
#    The type of request being made.
#    GET  - Requests a resource.
#    POST - Submits data to the server.
#
# 4. Resource path
#    The resource or endpoint being requested.
#    Example: /index.html or /api/login
#
# 5. HTTP status code
#    Indicates the result of the request.
#    200 - OK (successful request)
#    401 - Unauthorized (valid authentication is required)
#    404 - Not Found (requested resource does not exist)
#    500 - Internal Server Error
#
# 6. Response size
#    The assumed size of the server's response in bytes.
#    Example: 1024 bytes


# INTENTIONALLY MALFORMED DATA:
#
# "BAD LINE HERE"
#   Does not follow the expected six-field structure.
#   Tests whether a program can detect malformed records.
#
# The last line contains "not_a_number" in the response size field.
#   It has the correct number of fields but an invalid data type.
#   Tests whether a program validates individual field values.
#
# These represent two different kinds of validation problems:
#   - Structural validation: Does the record have the correct format?
#   - Value validation: Are the individual values valid?


# Create the file using a heredoc and output redirection.

cat << 'EOF' > sample.log
2025-02-01T10:00:01Z 10.0.0.1 GET /index.html 200 1024
2025-02-01T10:00:05Z 10.0.0.2 POST /api/login 401 256
2025-02-01T10:00:09Z 10.0.0.1 GET /app.js 200 4096
BAD LINE HERE
2025-02-01T10:00:12Z 10.0.0.3 GET /missing 404 128
2025-02-01T10:00:15Z 10.0.0.1 GET /index.html 200 1024
2025-02-01T10:00:20Z 10.0.0.2 GET /dashboard 500 512
2025-02-01T10:00:22Z 10.0.0.1 GET /api/login 200 not_a_number
EOF

# The closing EOF marks the end of the heredoc.
# It must appear on its own line without leading or trailing spaces.
# EOF itself is not written into sample.log.


# USEFUL COMMANDS FOR EXPLORING THE FILE:
#
# pwd
#   Display the current working directory.
#
# ls
#   List files in the current directory.
#
# cat sample.log
#   Display the entire contents of the file.
#
# grep "GET" sample.log
#   Display lines containing the text "GET".
#
# wc -l sample.log
#   Count the number of lines in the file.
#   Expected result: 8 lines (including malformed records).
#
# awk
#   Extract, validate, and process individual fields.
#
# sort
#   Arrange lines or field values in a particular order.
#
# uniq
#   Identify or count adjacent repeated lines.
#
# |
#   A pipe passes the standard output of one command
#   into the standard input of another command.
#   This allows multiple small commands to work together.


# POSSIBLE PRACTICE EXERCISES:
#
# - Count the total number of requests.
# - Identify unique IP addresses.
# - Count requests from each IP address.
# - Identify the most frequently requested resource.
# - Count requests by HTTP method.
# - Count successful and unsuccessful requests.
# - Calculate the total response size in bytes.
# - Calculate the average response size.
# - Detect malformed records.
# - Distinguish structural errors from invalid field values.
# - Process valid records without crashing on invalid records.
