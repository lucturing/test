module Mutations
  class EditUser < BaseMutation
    description 'Edit user and profile details'

    argument :anniversary, String, required: false
    argument :date_of_birth, String, required: false
    argument :email, String, required: false
    argument :first_name, String, required: false
    argument :legal_first_name, String, required: false
    argument :individual_annual_income, String, required: false
    argument :last_name, String, required: false
    argument :occupation, String, required: false
    argument :pay_frequency, String, required: false
    argument :phone_number, String, required: false
    argument :preferences, String, required: false
    argument :relationship_status, String, required: false
    argument :source_of_income, String, required: false
    argument :ssn,
             String,
             required: false,
             description: 'deprecated - do not use'
    argument :team_name, String, required: false
    argument :timezone, String, required: false
    argument :seen_ftes, [String], required: false

    # Address & Verification
    argument :city, String, required: false
    argument :skip_address_verify, Boolean, required: false
    argument :state, String, required: false
    argument :street_address_1, String, required: false
    argument :street_address_2, String, required: false
    argument :zipcode, String, required: false

    # Address & Verification
    argument :mailing_city, String, required: false
    argument :mailing_skip_address_verify, Boolean, required: false
    argument :mailing_state, String, required: false
    argument :mailing_street_address_1, String, required: false
    argument :mailing_street_address_2, String, required: false
    argument :mailing_zipcode, String, required: false

    # Partner attrs
    argument :pending_partner_first_name, String, required: false
    argument :pending_partner_last_name, String, required: false
    argument :pending_partner_date_of_birth, String, required: false

    # FBO Opt-in
    argument :for_fbo_opt_in, Boolean, required: false
    argument :ssn_token, String, required: false
    argument :ssn_last_4, String, required: false

    # Special Events
    argument :seen_special_event,
             String,
             required: false,
             description:
               'The name of the special event the user has seen and you dont want them to re-see'
    argument :dec_2021_attested, Boolean, required: false
    argument :rdc_jan_2022_attested, Boolean, required: false
    argument :june_2022_attested, Boolean, required: false
    argument :store_review_prompted, Boolean, required: false

    field :user, Types::UserType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(**args)
      unless current_user
        return(
          OpenStruct.new(
            user: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      # TODO: Move to Users::Updater
      if args[:seen_special_event]
        current_user.set_seen_special_event(args[:seen_special_event])
      end
      if args[:store_review_prompted]
        current_user.update(store_review_prompted_at: Time.current)
      end
      if args[:preferences]
        prefs =
          begin
            JSON.parse(args[:preferences])
          rescue StandardError
            current_user.preferences
          end
        current_user.update(preferences: prefs)
      end

      pfm_updater =
        Users::PfmUserUpdater.new(
          user: current_user,
          first_name: args[:first_name],
          last_name: args[:last_name],
          email: args[:email],
          phone_number: args[:phone_number]
        )
      if pfm_updater.valid_params?
        pfm_updater.process
      else
        return(
          OpenStruct.new(
            user: nil,
            errors:
              pfm_updater.errors.map do |e|
                error_response(e.keys.first, e.values.first)
              end
          )
        )
      end

      profile_updater =
        Users::ProfileUpdater.new(
          user: current_user,
          params: {
            anniversary: args[:anniversary],
            date_of_birth: args[:date_of_birth],
            legal_first_name:
              args[:legal_first_name]&.strip&.remove_smart_quotes,
            street_address_1: args[:street_address_1] || args[:street_address1],
            street_address_2: args[:street_address_2] || args[:street_address2],
            city: args[:city],
            state: args[:state],
            zipcode: args[:zipcode],
            mailing_city: args[:mailing_city],
            mailing_state: args[:mailing_state],
            mailing_street_address_1:
              args[:mailing_street_address_1] || args[:mailing_street_address1],
            mailing_street_address_2:
              args[:mailing_street_address_2] || args[:mailing_street_address2],
            mailing_zipcode: args[:mailing_zipcode],
            skip_address_verify: args[:skip_address_verify],
            ssn_last_4: args[:ssn_last_4],
            ssn_token: args[:ssn_token],
            dec_2021_attestation_at:
              if args[:dec_2021_attested] &&
                   !current_user.profile.dec_2021_attestation_at?
                Time.current
              else
                nil
              end,
            rdc_jan_2022_attestation_at:
              if args[:rdc_jan_2022_attested] &&
                   !current_user.profile.rdc_jan_2022_attestation_at?
                Time.current
              else
                nil
              end,
            june_2022_attested_at:
              if args[:june_2022_attested] &&
                   !current_user.profile.june_2022_attested_at?
                Time.current
              else
                nil
              end
          }.compact
        )

      if profile_updater.valid_params?
        profile_updater.process
      else
        return(
          OpenStruct.new(
            user: current_user,
            errors:
              profile_updater.errors.map do |e|
                error_response(e.keys.first, e.values.first)
              end
          )
        )
      end
      user_updater =
        Users::Updater.new(
          user: current_user,
          seen_ftes: args[:seen_ftes],
          relationship_status: args[:relationship_status],
          timezone: args[:timezone],
          pending_partner_first_name: args[:pending_partner_first_name],
          pending_partner_last_name: args[:pending_partner_last_name],
          pending_partner_date_of_birth: args[:pending_partner_date_of_birth]
        )
      if user_updater.valid_params?
        user_updater.process
      else
        return(
          OpenStruct.new(
            user: nil,
            errors:
              user_updater.errors.map do |e|
                error_response(e.keys.first, e.values.first)
              end
          )
        )
      end
      current_user.reload

      changed_fields = fields_changed_to_notify(args)
      if changed_fields.present? && current_user.accounts.present?
        UserMailer.profile_changed(user: current_user, fields: changed_fields)
          .deliver
      end

      log_event(name: 'user-updated', source: 'Mutations::EditUser')

      return OpenStruct.new(user: current_user, errors: [])
    end

    def fields_changed_to_notify(args)
      f = []
      if args[:street_address1].present? || args[:street_address_1].present? ||
           args[:street_address_2] != nil || args[:street_address2] != nil ||
           args[:city].present? || args[:state].present? ||
           args[:zipcode].present?
        f << %w[address]
      end
      f << ['phone number'] if args[:phone_number].present?
      f << %w[email] if args[:email].present?
      f
    end

    def validation_error(args)
      if args[:first_name]
        unless valid_name?(convert_quotes(args[:first_name]))
          return(
            OpenStruct.new(
              user: nil,
              errors: [
                error_response(
                  'first_name',
                  'Sorry, we only allow letters, apostrophes or dashes in your first name.'
                )
              ]
            )
          )
        end
      end

      if args[:last_name]
        unless valid_name?(convert_quotes(args[:last_name]))
          return(
            OpenStruct.new(
              user: nil,
              errors: [
                error_response(
                  'last_name',
                  'Sorry, we only allow letters, apostrophes or dashes in your last name.'
                )
              ]
            )
          )
        end
      end
    end
  end
end
