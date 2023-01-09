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

      if args[:seen_special_event]
        current_user.set_seen_special_event(args[:seen_special_event])
      end

      error = validation_error(args)
      return error if error

      to_update = {}
      if args[:first_name].present?
        if args[:first_name].to_s.length > ::Profile::MAX_NAME_LENGTH
          return(
            OpenStruct.new(
              user: nil,
              errors: [
                error_response(
                  'first_name',
                  "Sorry, first name cannot be longer than #{::Profile::MAX_NAME_LENGTH} characters."
                )
              ]
            )
          )
        end

        to_update[:first_name] = convert_quotes(args[:first_name].strip)
      end

      if args[:last_name].present?
        if args[:last_name].to_s.length > ::Profile::MAX_NAME_LENGTH
          return(
            OpenStruct.new(
              user: nil,
              errors: [
                error_response(
                  'last_name',
                  "Sorry, last name cannot be longer than #{::Profile::MAX_NAME_LENGTH} characters."
                )
              ]
            )
          )
        end
        to_update[:last_name] = convert_quotes(args[:last_name].strip)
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

      if args[:email].present? && args[:email] != current_user.email
        if args[:email].to_s.length > ::Profile::MAX_EMAIL_LENGTH
          return(
            OpenStruct.new(
              user: nil,
              errors: [
                error_response(
                  'email',
                  "Email cannot be longer than #{::Profile::MAX_EMAIL_LENGTH} characters."
                )
              ]
            )
          )
        end

        if PfmUser
             .where(email: args[:email])
             .where.not(id: current_user.pfm_user.id)
             .map(&:user)
             .present?
          return(
            OpenStruct.new(
              user: nil,
              errors: [
                error_response('email', 'That email address is already in-use.')
              ]
            )
          )
        else
          if Invitation.unclaimed.where(email: args[:email]).exists?
            return(
              OpenStruct.new(
                user: nil,
                errors: [
                  error_response(
                    'email',
                    'An invitation for that email already exists.'
                  )
                ]
              )
            )
          else
            to_update[:email] = args[:email]
          end
        end
      end

      if args[:phone_number].present?
        clean_number = args[:phone_number].gsub(/\D+/, '')

        if clean_number != current_user.phone_number
          if PfmUser
               .where(phone_number: clean_number)
               .where.not(id: current_user.pfm_user.id)
               .map(&:user)
               .present?
            return(
              OpenStruct.new(
                user: nil,
                errors: [
                  error_response(
                    'phone_number',
                    'That phone number is already in-use.'
                  )
                ]
              )
            )
          else
            if Invitation.unclaimed.where(phone_number: clean_number).exists?
              return(
                OpenStruct.new(
                  user: nil,
                  errors: [
                    error_response(
                      'phone_number',
                      'That phone number has an unclaimed invitation.'
                    )
                  ]
                )
              )
            else
              to_update[:phone_number] = clean_number
            end
          end
        end
      end

      if to_update.keys.size > 0
        current_user.pfm_user.update(to_update)
        log_event(
          name: 'pfm-user-updated',
          source: 'Mutations::EditUser',
          data: {
            updates: to_update.keys
          }
        )
      end

      profile_args = args
      if args[:legal_first_name]&.strip&.present?
        profile_args[:legal_first_name] = args[:legal_first_name].strip
      end

      if args[:dec_2021_attested]
        profile_args[:dec_2021_attestation_at] =
          Time.current unless current_user.profile.dec_2021_attestation_at
      end
      if args[:rdc_jan_2022_attested]
        profile_args[:rdc_jan_2022_attestation_at] =
          Time.current unless current_user.profile.rdc_jan_2022_attestation_at
      end

      if args[:june_2022_attested]
        unless current_user.profile.june_2022_attested_at
          profile_args[:june_2022_attested_at] = Time.current
        end
      end

      profile_updater =
        Users::ProfileUpdater.new(
          user: current_user,
          params: args.merge(profile_args)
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
      if args[:legal_first_name].present?
        unless valid_name?(convert_quotes(args[:legal_first_name]))
          return(
            OpenStruct.new(
              user: nil,
              errors: [
                error_response(
                  'legal_first_name',
                  'Sorry, we only allow letters, apostrophes or dashes in your first name.'
                )
              ]
            )
          )
        end
      end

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

      %i[date_of_birth pending_partner_date_of_birth].map do |f|
        if args[f].present?
          begin
            Date.parse(args[f])
          rescue ArgumentError
            return(
              OpenStruct.new(
                user: nil,
                errors: [
                  error_response(
                    f.to_s,
                    'Date of birth must be an actual valid date.'
                  )
                ]
              )
            )
          end
        end
      end

      if args[:ssn] && ENV['RESTRICTED_SSNS'].to_s.present?
      end
    end
  end
end
