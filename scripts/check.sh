failed=0

for command in 'test -z "$(gofmt -l .)"' 'go build ./...' 'go vet ./...' 'GOFLAGS=-trimpath go test ./...'; do
    if output=$(eval "$command" 2>&1); then
        printf 'PASS %s\n' "$command"
    else
        printf 'FAIL %s\n' "$command"
        if [ -n "$output" ]; then
            printf '%s\n' "$output"
        fi
        failed=$((failed + 1))
    fi
done

if [ "$failed" -eq 0 ]; then
    printf 'check: all 4 steps passed\n'
    exit 0
fi
printf 'check: %s of 4 steps failed\n' "$failed"
exit 1
