AnalyticsProfile.find_each do |p|
  user_analytics_events = p.user.analytics_events

  signup_event = user_analytics_events.find_by(name: 'sign-up')
  account_create_event = user_analytics_events.find_by(name: 'create-account')
  partner_invite_event =
    user_analytics_events.find_by(name: 'partner-invite-sent')

  p.update_if_nil(
    signup_flow: signup_event&.data['path'],
    signup_modality: account_create_event&.source,
    claimed_invitation_at:
      signup_event&.data['path'] == 'invite' ? signup_event.created_at : nil,
    invited_partner_at: partner_invite_event&.created_at
  )
end
