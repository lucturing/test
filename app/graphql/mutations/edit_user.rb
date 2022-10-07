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
    argument :ssn, String, required: false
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

      if args[:for_fbo_opt_in] == true
        opt_in = FboMigration::OptIn.new(current_user, args)
        opt_in.process
        if opt_in.errors.any?
          errors =
            opt_in.errors.flat_map do |error_hash|
              error_hash.map { |k, v| error_response(k, v) }
            end
          return OpenStruct.new(user: nil, errors: errors)
        else
          return OpenStruct.new(user: current_user.reload, errors: [])
        end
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

      if args_includes_address?(args)
        if args[:city].to_s.length > ::Profile::MAX_CITY_LENGTH
          return(
            OpenStruct.new(
              user: current_user,
              errors: [
                error_response(
                  'city',
                  "City names must be #{::Profile::MAX_CITY_LENGTH} characters or less. Please use the shortened version."
                )
              ]
            )
          )
        end

        if args[:city].to_s.blank?
          return(
            OpenStruct.new(
              user: current_user,
              errors: [error_response('city', 'City name cannot be blank.')]
            )
          )
        end

        if args[:street_address_1].blank?
          return(
            OpenStruct.new(
              user: current_user,
              errors: [
                error_response(
                  'street_address_1',
                  'Street address cannot be blank.'
                )
              ]
            )
          )
        end

        if args[:street_address_1].to_s.length > ::Profile::MAX_STREET_LENGTH
          return(
            OpenStruct.new(
              user: current_user,
              errors: [
                error_response(
                  'street_address_1',
                  "Street address must be #{::Profile::MAX_STREET_LENGTH} characters or less. Please use the shortened version."
                )
              ]
            )
          )
        end

        if args[:skip_address_verify].to_s != 'true'
          verified =
            Address::Verifier.new(
              street_address_one:
                (args[:street_address_1] || args[:street_address1])&.strip,
              city: args[:city]&.strip,
              state: args[:state],
              zipcode: args[:zipcode]
            ).verified?

          if !verified
            log_event(
              name: 'user-update-failed',
              source: 'Mutations::EditUser',
              data: {
                errors: [
                  error_response('street_address_1', 'is not a valid address')
                ]
              }
            )
            return(
              OpenStruct.new(
                user: current_user,
                errors: [
                  error_response('street_address_1', 'is not a valid address')
                ]
              )
            )
          end
        end
      end

      if args_includes_mailing_address?(args)
        if args[:mailing_city].strip.to_s.length > Profile::MAX_CITY_LENGTH
          return(
            OpenStruct.new(
              user: current_user,
              errors: [
                error_response(
                  'mailing_city',
                  "City names must be #{Profile::MAX_CITY_LENGTH} characters or less. Please use the shortened version."
                )
              ]
            )
          )
        end

        if args[:mailing_city].blank?
          return(
            OpenStruct.new(
              user: current_user,
              errors: [
                error_response('mailing_city', 'City name cannot be blank.')
              ]
            )
          )
        end

        if args[:mailing_street_address_1].blank?
          return(
            OpenStruct.new(
              user: current_user,
              errors: [
                error_response(
                  'mailing_street_address_1',
                  'Street address cannot be blank.'
                )
              ]
            )
          )
        end

        if args[:mailing_street_address_1].to_s.length >
             ::Profile::MAX_STREET_LENGTH
          return(
            OpenStruct.new(
              user: current_user,
              errors: [
                error_response(
                  'street_address_1',
                  "Street address must be #{::Profile::MAX_STREET_LENGTH} characters or less. Please use the shortened version."
                )
              ]
            )
          )
        end

        if args[:skip_address_verify].to_s != 'true'
          verified =
            Address::Verifier.new(
              street_address_one:
                (
                  args[:mailing_street_address_1] ||
                    args[:mailing_street_address1]
                )&.strip,
              city: args[:mailing_city]&.strip,
              state: args[:mailing_state],
              zipcode: args[:mailing_zipcode]
            ).verified?

          if !verified
            log_event(
              name: 'user-update-failed',
              source: 'Mutations::EditUser',
              data: {
                errors: [
                  error_response(
                    'mailing_street_address_1',
                    'is not a valid address'
                  )
                ]
              }
            )
            return(
              OpenStruct.new(
                user: current_user,
                errors: [
                  error_response(
                    'mailing_street_address_1',
                    'is not a valid address'
                  )
                ]
              )
            )
          end
        end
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

      updater =
        Users::ProfileUpdater.new(user: current_user, params: profile_args)
      updater.update
      current_user.reload

      if args[:seen_ftes] && args[:seen_ftes].present?
        current_user.update(seen_ftes: args[:seen_ftes])
      end

      if args[:relationship_status].present?
        current_user.relationships.last&.update(
          status: args[:relationship_status]
        )
      end

      if args[:team_name].present?
        current_user.update(team_name: args[:team_name])
        if current_user.partner
          current_user.partner.update(team_name: args[:team_name])
        end
      elsif args[:team_name] == ' '
        return(
          OpenStruct.new(
            user: nil,
            errors: [
              error_response(
                'team_name',
                'Sorry, your team name must be entered.'
              )
            ]
          )
        )
      end

      if args[:timezone].present?
        if ActiveSupport::TimeZone[args[:timezone]]
          current_user.update(timezone: args[:timezone])
        end
      end

      # Partner Details
      if args[:pending_partner_first_name] &&
           args[:pending_partner_first_name].gsub(/[^^A-Za-z\s\&,-]/, '') ==
             args[:pending_partner_first_name]
        if args[:pending_partner_first_name].to_s.length >
             ::Profile::MAX_NAME_LENGTH
          return(
            OpenStruct.new(
              user: nil,
              errors: [
                error_response(
                  'pending_partner_first_name',
                  "Sorry, your partner's first name cannot be longer than #{::Profile::MAX_NAME_LENGTH} characters."
                )
              ]
            )
          )
        end
        current_user.pending_partner_first_name =
          args[:pending_partner_first_name]
      end

      if args[:pending_partner_last_name] &&
           args[:pending_partner_last_name].gsub(/[^^A-Za-z\s\&,-]/, '') ==
             args[:pending_partner_last_name]
        if args[:pending_partner_last_name].to_s.length >
             ::Profile::MAX_NAME_LENGTH
          return(
            OpenStruct.new(
              user: nil,
              errors: [
                error_response(
                  'pending_partner_last_name',
                  "Sorry, your partner's last name cannot be longer than #{::Profile::MAX_NAME_LENGTH} characters."
                )
              ]
            )
          )
        end
        current_user.pending_partner_last_name =
          args[:pending_partner_last_name]
      end

      if args[:pending_partner_date_of_birth]
        current_user.pending_partner_date_of_birth =
          args[:pending_partner_date_of_birth]
      end

      current_user.save

      changed_fields = fields_changed_to_notify(args)
      if changed_fields.present? && current_user.accounts.present?
        UserMailer.profile_changed(user: current_user, fields: changed_fields)
          .deliver
      end

      log_event(name: 'user-updated', source: 'Mutations::EditUser')

      return OpenStruct.new(user: current_user, errors: [])
    end

    def args_includes_address?(args)
      (args.has_key?(:street_address_1) || args.has_key?(:street_address1)) &&
        args.has_key?(:city) && args.has_key?(:state) && args.has_key?(:zipcode)
    end

    def args_includes_mailing_address?(args)
      (
        args.has_key?(:mailing_street_address_1) ||
          args.has_key?(:mailing_street_address1)
      ) && args.has_key?(:mailing_city) && args.has_key?(:mailing_state) &&
        args.has_key?(:mailing_zipcode)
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
        list = ENV['RESTRICTED_SSNS'].to_s.split(',')
        if list.include?(args[:ssn].to_s)
          return(
            OpenStruct.new(
              user: current_user,
              errors: [error_response('ssn', 'Is not a valid SSN')]
            )
          )
        end
      end
    end
  end
end
