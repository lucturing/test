# Managing System Global Platform Status

Status can be set with:

```
$ heroku run rake set_system_status -m 'hello there aditi. nice to see you' -l 'error' -r production
```

Status can be cleared with:

```
$ heroku run rake clear_system_status -r production
```