user = User.find_by(email: 'capen+042323@askzeta.com')

title = 'Testing testing 123 - Zeta Plus'
body = 'Tap me to go to Zeta Plus!'
event = 'testing'
meta = { 'grouping' => 'zetaplus' }

alert =
  Alert.create(
    user: user,
    title: title,
    subtitle: body,
    event: event,
    meta: meta
  )

PushNotifications::Creator.new(
  user: user,
  title: title,
  body: body,
  event: event,
  meta: meta,
  no_rollup: true,
  priority: 'high'
).create
