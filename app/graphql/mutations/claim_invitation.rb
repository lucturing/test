module Mutations
  class ClaimInvitation < BaseMutation
    description 'Validates the 2FA code to verify a Zeta invitation'

    argument :claim_token, String, required: true
    argument :verification_code, String, required: true
    argument :duuid, String, required: false
    argument :platform, String, required: false
    argument :device_name, String, required: false
    argument :os_platform, String, required: false

    field :auth_token, String, null: true
    field :user, Types::UserType, null: true
    field :errors, [Types::ErrorType], null: true
    field :temp_pass, String, null: true

    def resolve(
      claim_token:,
      verification_code:,
      duuid: nil,
      platform: 'mobile',
      device_name: nil,
      os_platform: nil
    )
      invitation = Invitation.find_by(claim_token: claim_token)

      unless invitation
        return(
          OpenStruct.new(
            errors: [error_response('claim_token', 'does not exist')],
            user: nil,
            auth_token: nil,
            temp_pass: nil
          )
        )
      end

      if invitation.claimed?
        return(
          OpenStruct.new(
            errors: [error_response('claim_token', 'is already claimed')],
            user: nil,
            auth_token: nil,
            temp_pass: nil
          )
        )
      end

      unless verification_code.to_s == invitation.verification_code.to_s
        return(
          OpenStruct.new(
            errors: [error_response('verification_code', 'is invalid')],
            user: nil,
            auth_token: nil,
            temp_pass: nil
          )
        )
      end

      sender = invitation.sender

      unless sender
        return(
          OpenStruct.new(
            errors: [
              error_response('claim_token', 'is invalid, sender doesnt exist')
            ],
            user: nil,
            auth_token: nil,
            temp_pass: nil
          )
        )
      end

      ## check that the email on the invitation doesnt already exist as a user and already have a partner
      existing = PfmUser.find_by(email: invitation.email)&.user
      if existing && existing.partner.present?
        return(
          OpenStruct.new(
            errors: [
              error_response(
                'claim_token',
                "#{invitation.email} already has a partner"
              )
            ],
            user: nil,
            auth_token: nil,
            temp_pass: nil
          )
        )
      end

      if current_user
        user = current_user
        user.update(user_type: 'partner')
        pfm_user = current_user.pfm_user
      else
        user = User.new(user_type: 'partner', team_name: sender.team_name)
        temp_pass = nil
        pfm_user = PfmUser.find_by(email: invitation.email)
      end

      existing_pfm = true
      if pfm_user
        pfm_user.update(
          first_name: sender.pending_partner_first_name.to_s,
          last_name: sender.pending_partner_last_name.to_s,
          email: invitation.email,
          phone_number: invitation.phone_number
        )

        user.pfm_user = pfm_user
      else
        existing_pfm = false
        temp_pass = SecureRandom.hex
        pfm_user =
          PfmUser.create(
            first_name: sender.pending_partner_first_name.to_s,
            last_name: sender.pending_partner_last_name.to_s,
            email: invitation.email,
            phone_number: invitation.phone_number,
            password: temp_pass
          )
        if pfm_user.persisted?
          user.pfm_user = pfm_user
        else
          return(
            OpenStruct.new(
              errors: model_errors(pfm_user),
              user: nil,
              auth_token: nil,
              temp_pass: nil
            )
          )
        end
      end

      user.team_name = sender.team_name

      begin
        user.save
      rescue ActiveRecord::RecordNotUnique
        return(
          OpenStruct.new(
            errors: model_errors(user),
            user: nil,
            auth_token: nil,
            temp_pass: nil
          )
        )
      end

      unless user.persisted?
        return(
          OpenStruct.new(
            errors: model_errors(user),
            user: nil,
            auth_token: nil,
            temp_pass: nil
          )
        )
      end

      AnalyticsEvent.create(
        user: user,
        pfm_identity: user.reportable_identity,
        name: 'sign-up',
        data: {
          pfm_user: existing_pfm,
          user_type: 'partner',
          path: 'invite'
        },
        source: 'ruby',
        target: 'mixpanel'
      )
      invitation.update(claimed_at: Time.now.utc)
      Relationship.create_couple(
        user: sender,
        partner: user,
        status: sender.pending_relationship_status
      )

      partner_profile = user.partner.profile
      user.profile.update(
        street_address_1: partner_profile.street_address_1,
        street_address_2: partner_profile.street_address_2,
        city: partner_profile.city,
        state: partner_profile.state,
        zipcode: partner_profile.zipcode,
        date_of_birth: sender.pending_partner_date_of_birth,
        mailing_street_address_1: partner_profile.mailing_street_address_1,
        mailing_street_address_2: partner_profile.mailing_street_address_2,
        mailing_city: partner_profile.mailing_city,
        mailing_state: partner_profile.mailing_state,
        mailing_zipcode: partner_profile.mailing_zipcode
      )

      if duuid.present?
        dr = user.device_registrations.find_or_create_by(duuid: duuid)

        device_registration_updates = {}

        device_registration_updates[:platform] =
          os_platform.strip if os_platform.present?

        if device_name.present?
          device_registration_updates[:device_name] = device_name.strip
        end

        if device_registration_updates.keys.size > 0
          dr.update(device_registration_updates)
        end
      end

      sender.update(
        pending_partner_first_name: nil,
        pending_partner_last_name: nil,
        pending_relationship_status: nil,
        pending_partner_date_of_birth: nil
      )

      notif_msg =
        "[Joint Cards - #{ENV['SERVER_ENV']} - #{platform} - Partner]\n"
      notif_msg +=
        "#{user.first_name} (#{user.email}) joined #{sender.first_name} (#{
          sender.email
        })\n"
      notif_msg += "Source: Partner Invite\n"
      notif_msg += 'Notes: none'

      SlackNotifier.send(notif_msg, user_activity: true)

      AppMetric.today.increment(metric: :new_user_count, amount: 1)
      AppMetric.today.increment(metric: :new_relationship_count, amount: 1)
      Analytics::BranchTrackEventJob.perform_later(
        global_id: user.global_id,
        event: 'P2_Claimed',
        ip: context.dig(:log_params, :ip_address)
      )
      Analytics::Facebook.new.log_event(event_name: 'P2_Claimed', user: user)
      Analytics::Ga.new.log_event(event_name: 'P2_Claimed', user: user)
      OpenStruct.new(
        errors: [],
        user: user,
        auth_token: pfm_user.auth_token,
        temp_pass: temp_pass
      )
    end
  end
end
