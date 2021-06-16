module Mutations
  class EditUser < BaseMutation
    description 'Edit user and profile details'

    argument :anniversary, String, required: false
    argument :date_of_birth, String, required: false
    argument :email, String, required: false
    argument :first_name, String, required: false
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

    field :user, Types::UserType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(**args)
      unless current_user
        return(
          OpenStruct.new(
            user: nil, errors: [error_response('user', 'must be signed in')]
          )
        )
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

      if args[:first_name]
        unless args[:first_name].gsub(/[^A-Za-z\s\&,-]/, '') ==
                 args[:first_name]
          return(
            OpenStruct.new(
              user: nil,
              errors: [
                error_response(
                  'first_name',
                  'Sorry, we only allow letters or a - in your first name.'
                )
              ]
            )
          )
        end
      end

      if args[:last_name]
        unless args[:last_name].gsub(/[^A-Za-z\s\&,-]/, '') == args[:last_name]
          return(
            OpenStruct.new(
              user: nil,
              errors: [
                error_response(
                  'last_name',
                  'Sorry, we only allow letters or a - in your last name.'
                )
              ]
            )
          )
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

      to_update = {}
      if args[:first_name].present?
        to_update[:first_name] = args[:first_name].strip
      end
      if args[:last_name].present?
        to_update[:last_name] = args[:last_name].strip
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
        if PfmUser.where(email: args[:email]).where.not(
             id: current_user.pfm_user.id
           ).map(&:user).present?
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
      if args[:phone_number].present? &&
           args[:phone_number] != current_user.phone_number
        if PfmUser.where(phone_number: args[:phone_number]).where.not(
             id: current_user.pfm_user.id
           ).map(&:user).present?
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
          if Invitation.unclaimed.where(email: args[:email]).exists?
            return(
              OpenStruct.new(
                user: nil,
                errors: [
                  error_response(
                    'email',
                    'That phone number has an unclaimed invitation.'
                  )
                ]
              )
            )
          else
            to_update[:phone_number] = args[:phone_number]
          end
        end
      end

      if to_update.keys.size > 0
        current_user.pfm_user.update(to_update)
        log_event(
          name: 'pfm-user-updated',
          source: 'Mutations::EditUser',
          data: { updates: to_update.keys }
        )
      end

      if args_includes_address?(args) &&
           args[:skip_address_verify].to_s != 'true'
        verified =
          Address::Verifier.new(
            street_address_one:
              (args[:street_address_1] || args[:street_address1]),
            city: args[:city],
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

      if args_includes_mailing_address?(args) &&
           args[:skip_address_verify].to_s != 'true'
        verified =
          Address::Verifier.new(
            street_address_one:
              (
                args[:mailing_street_address_1] ||
                  args[:mailing_street_address1]
              ),
            city: args[:mailing_city],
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

      update_user_profile(args)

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
        current_user.pending_partner_first_name =
          args[:pending_partner_first_name]
      end
      if args[:pending_partner_last_name] &&
           args[:pending_partner_last_name].gsub(/[^^A-Za-z\s\&,-]/, '') ==
             args[:pending_partner_last_name]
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

    def update_user_profile(args)
      to_update = {}

      # Address Details - the missing _ before 1 and 2 is important b/c of how it formats fields
      if args[:street_address_1].present?
        to_update[:street_address_1] = args[:street_address_1]
      end
      if args[:street_address_2] != nil
        to_update[:street_address_2] = args[:street_address_2]
      end
      if args[:street_address1].present?
        to_update[:street_address_1] = args[:street_address1]
      end
      if args[:street_address2] != nil
        to_update[:street_address_2] = args[:street_address2]
      end
      if args[:city].present? &&
           args[:city].gsub(/[^^A-Za-z\s\&,-]/, '') == args[:city]
        to_update[:city] = args[:city]
      end
      to_update[:state] = args[:state] if args[:state].present?
      to_update[:zipcode] = args[:zipcode] if args[:zipcode].present?

      # Mailing Address Details - the missing _ before 1 and 2 is important b/c of how it formats fields
      if args[:mailing_street_address_1].present?
        to_update[:mailing_street_address_1] = args[:mailing_street_address_1]
      end
      if args[:mailing_street_address_2] != nil
        to_update[:mailing_street_address_2] = args[:mailing_street_address_2]
      end
      if args[:mailing_street_address1].present?
        to_update[:mailing_street_address_1] = args[:mailing_street_address1]
      end
      if args[:mailing_street_address2] != nil
        to_update[:mailing_street_address_2] = args[:mailing_street_address2]
      end
      if args[:mailing_city].present? &&
           args[:mailing_city].gsub(/[^^A-Za-z\s\&,-]/, '') ==
             args[:mailing_city]
        to_update[:mailing_city] = args[:mailing_city]
      end
      if args[:mailing_state].present? &&
           args[:mailing_state].gsub(/[^^A-Za-z\s\&,-]/, '') ==
             args[:mailing_state]
        to_update[:mailing_state] = args[:mailing_state]
      end
      if args[:mailing_zipcode].present?
        to_update[:mailing_zipcode] = args[:mailing_zipcode]
      end

      if args[:anniversary].present?
        to_update[:anniversary] = args[:anniversary]
        if current_user.partner
          current_user.partner.profile.update(anniversary: args[:anniversary])
        end
      end

      if args[:date_of_birth].present?
        to_update[:date_of_birth] = args[:date_of_birth]
      end

      # Encrypted data - Strongbox auto-encrypts on setting

      if args[:ssn].present?
        to_update[:ssn] = args[:ssn]
        to_update[:ssn_last_4] = args[:ssn].last(4)
      end

      if args[:first_name].present? &&
           current_user.profile.legal_first_name.blank?
        to_update[:legal_first_name] = args[:first_name].strip
      end

      current_user.profile.update(to_update) if to_update.keys.size > 0
    end

    def args_includes_address?(args)
      (args[:street_address_1].present? || args[:street_address1].present?) &&
        args[:city].present? && args[:state].present? && args[:zipcode].present?
    end

    def args_includes_mailing_address?(args)
      (
        args[:mailing_street_address_1].present? ||
          args[:mailing_street_address1].present?
      ) && args[:mailing_city].present? && args[:mailing_state].present? &&
        args[:mailing_zipcode].present?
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
  end
end
