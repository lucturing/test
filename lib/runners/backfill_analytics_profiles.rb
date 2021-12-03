User
  .where(user_type: 'primary')
  .find_each do |u|
    a_profile = u.analytics_profile
    next if a_profile.blank?

    events = u.analytics_events
    signup_event = events.find_by(name: 'sign-up')
    account_create_event =
      events.find_by(name: %w[create-account account-secured])
    partner_invite_event = events.find_by(name: 'partner-invite-sent')

    a_profile.update_if_nil(
      signup_flow: signup_event&.data&.fetch('path', nil),
      signup_modality: account_create_event&.source,
      claimed_invitation_at: nil,
      invited_partner_at: partner_invite_event&.created_at
    )

    u.partners.each do |partner|
      pa_profile = partner.analytics_profile
      next if pa_profile.blank?

      partner_events = partner.analytics_events
      p_signup_event = partner_events.find_by(name: 'sign-up')
      p_account_create_event =
        partner_events.find_by(name: %w[create-account account-secured])

      pa_profile.update_if_nil(
        signup_flow: p_signup_event&.data&.fetch('path', nil),
        signup_modality: p_account_create_event&.source,
        claimed_invitation_at:
          if p_signup_event&.data&.fetch('path', nil) == 'invite'
            p_signup_event.created_at
          else
            nil
          end,
        invited_partner_at: nil
      )
    end
  end
