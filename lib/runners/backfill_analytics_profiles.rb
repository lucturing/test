AnalyticsProfile.find_each do |p|
  user_analytics_events = p.user.analytics_events

  signup_event = user_analytics_events.find_by(name: 'sign-up')
  account_create_event = user_analytics_events.find_by(name: 'create-account')
  partner_invite_event =
    user_analytics_events.find_by(name: 'partner-invite-sent')

  p.update_if_nil(
    signup_flow: signup_event&.data&.fetch('path', nil),
    signup_modality: account_create_event&.source,
    claimed_invitation_at:
      if signup_event&.data&.fetch('path', nil) == 'invite'
        signup_event.created_at
      else
        nil
      end,
    invited_partner_at: partner_invite_event&.created_at
  )
end
