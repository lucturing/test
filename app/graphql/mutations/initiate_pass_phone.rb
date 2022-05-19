module Mutations
  class InitiatePassPhone < BaseMutation
    description 'Fast tracks invitation claiming for the signed in user to bring their partner online for pass the phone workflow'

    argument :claim_token,
             String,
             required: true,
             description:
               'The claim token of the invitation sent by the current user.'
    argument :platform, String, required: false

    field :partner,
          Types::UserType,
          null: true,
          description: 'The newly created partner'
    field :temp_pass,
          String,
          null: true,
          description: 'The temp pass needed to set a password for the new user'
    field :errors,
          [Types::ErrorType],
          null: true,
          description: 'Any errors that occur during initiation'
    field :existing_pfm,
          Boolean,
          null: true,
          description: 'Whether the new partner was an existing pfm user or not'

    def resolve(claim_token:, platform: 'mobile')
      unless current_user
        return(
          OpenStruct.new(
            partner: nil,
            errors: [error_response('user', 'must be signed in')],
            temp_pass: nil,
            existing_pfm: false
          )
        )
      end

      if current_user.partner
        return(
          OpenStruct.new(
            partner: nil,
            errors: [error_response('user', 'already has a partner')],
            temp_pass: nil,
            existing_pfm: false
          )
        )
      end

      inv = current_user.invitations.find_by(claim_token: claim_token)
      unless inv
        return(
          OpenStruct.new(
            partner: nil,
            errors: [error_response('claim_token', 'is invalid')],
            temp_pass: nil,
            existing_pfm: false
          )
        )
      end

      if inv.claimed?
        return(
          OpenStruct.new(
            errors: [error_response('claim_token', 'is already claimed')],
            partner: nil,
            temp_pass: nil,
            existing_pfm: false
          )
        )
      end

      pfm = PfmUser.find_by(email: inv.email)

      if pfm && pfm.user.present?
        return(
          OpenStruct.new(
            errors: [error_response('email', 'is already taken')],
            partner: nil,
            temp_pass: nil,
            existing_pfm: false
          )
        )
      end

      partner = User.new(user_type: 'partner', team_name: inv.sender.team_name)
      temp_pass = SecureRandom.hex
      existing_pfm = pfm.present?

      if pfm
        pfm.update(
          first_name: current_user.pending_partner_first_name.to_s,
          last_name: current_user.pending_partner_last_name.to_s,
          phone_number: inv.phone_number
        )
      else
        pfm =
          PfmUser.create(
            first_name: current_user.pending_partner_first_name.to_s,
            last_name: current_user.pending_partner_last_name.to_s,
            email: inv.email,
            phone_number: inv.phone_number,
            password: temp_pass
          )
        unless pfm.persisted?
          return(
            OpenStruct.new(
              partner: nil,
              errors: model_errors(pfm),
              temp_pass: nil,
              existing_pfm: false
            )
          )
        end
      end

      partner.pfm_user = pfm
      partner.team_name = inv.sender.team_name
      partner.onboarding_status = 'pass-device-pre-password'

      if partner.save
        AnalyticsEvent.create(
          user: partner,
          pfm_identity: partner.reportable_identity,
          name: 'sign-up',
          data: {
            pfm_user: existing_pfm,
            user_type: 'partner',
            path: 'pass-the-phone'
          },
          source: 'ruby',
          target: 'mixpanel'
        )
        inv.update(claimed_at: Time.now.utc)
        Relationship.create_couple(
          user: current_user,
          partner: partner,
          status: current_user.pending_relationship_status
        )

        partner.profile.update(
          street_address_1: current_user.profile.street_address_1,
          street_address_2: current_user.profile.street_address_2,
          city: current_user.profile.city,
          state: current_user.profile.state,
          zipcode: current_user.profile.zipcode,
          date_of_birth: current_user.pending_partner_date_of_birth,
          mailing_street_address_1:
            current_user.profile.mailing_street_address_1,
          mailing_street_address_2:
            current_user.profile.mailing_street_address_2,
          mailing_city: current_user.profile.mailing_city,
          mailing_state: current_user.profile.mailing_state,
          mailing_zipcode: current_user.profile.mailing_zipcode
        )

        current_user.update(
          pending_partner_first_name: nil,
          pending_partner_last_name: nil,
          pending_relationship_status: nil,
          pending_partner_date_of_birth: nil
        )

        notif_msg =
          "[Joint Cards - #{ENV['SERVER_ENV']} - #{
            platform
          } Pass Device - Partner]\n"
        notif_msg +=
          "#{partner.first_name} (#{partner.email}) joined #{
            current_user.first_name
          } (#{current_user.email})\n"
        notif_msg += "Source: pass device\n"
        notif_msg += 'Notes: none'

        SlackNotifier.send(notif_msg, user_activity: true)
        AppMetric.today.increment(metric: :new_user_count, amount: 1)
        AppMetric.today.increment(metric: :new_relationship_count, amount: 1)

        Analytics::Branch.track_custom(
          global_id: current_user.global_id,
          event: 'P2_Claimed',
          ip:
            current_user
              .analytics_events
              .where.not(ip_address: nil)
              .last
              &.ip_address
        )
        Analytics::Facebook.new.log_event(
          event_name: 'P2_Claimed',
          user: current_user
        )
        Analytics::Ga.new.log_event(
          event_name: 'P2_Claimed',
          user: current_user
        )
        AsyncClientEvent.create(
          user: current_user,
          name: 'P2_Claimed',
          target: 'firebase'
        )

        OpenStruct.new(
          errors: [],
          partner: partner,
          temp_pass: temp_pass,
          existing_pfm: existing_pfm
        )
      else
        OpenStruct.new(
          partner: nil,
          errors: model_errors(partner),
          temp_pass: nil,
          existing_pfm: existing_pfm
        )
      end
    end
  end
end
