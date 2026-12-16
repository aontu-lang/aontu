import "time"
a: time.Time & "2026-02-28T09:30:00+01:00"
b: time.Parse(time.RFC3339, "2026-02-28T09:30:00+01:00")
