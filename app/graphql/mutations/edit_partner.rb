module Mutations
  class EditPartner < BaseMutation
    description "Edit the current user's partner and profile details"

    argument :date_of_birth,
             String,
             required: false,
             description: "The partner's date of birth in YYYY-MM-DD format"
    argument :email,
             String,
             required: false,
             description: "The partner's email address"
    argument :first_name,
             String,
             required: false,
             description: "The partner's first name"
    argument :legal_first_name,
             String,
             required: false,
             description: "The partner's legal first name"
    argument :last_name,
             String,
             required: false,
             description: "The partner's last name"
    argument :phone_number,
             String,
             required: false,
             description: "The partner's phone number"
    argument :ssn,
             String,
             required: false,
             description: "The partner's social security number"
    argument :ssn_token,
             String,
             required: false,
             description: 'Tokenized value for SSN'
    argument :ssn_last_4, String, required: false

    # Address & Verification
    argument :city, String, required: false, description: "The partner's city"
    argument :state, String, required: false, description: "The partner's state"
    argument :street_address_1,
             String,
             required: false,
             description: "The partner's street address"
    argument :street_address_2,
             String,
             required: false,
             description: "The partner's street address 2"
    argument :zipcode,
             String,
             required: false,
             description: "The partner's zipcode"
    argument :skip_address_verify,
             Boolean,
             required: false,
             description: 'If we should skip address verification'
    argument :mailing_city, String, required: false
    argument :mailing_skip_address_verify, Boolean, required: false
    argument :mailing_state, String, required: false
    argument :mailing_street_address_1, String, required: false
    argument :mailing_street_address_2, String, required: false
    argument :mailing_zipcode, String, required: false

    field :user, Types::UserType, null: true, description: 'The updated partner'
    field :errors, [Types::ErrorType], null: true, description: 'Any errors'

    def resolve(**args)
      unless current_user
        return(
          OpenStruct.new(
            user: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      partner = current_user.partner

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

        to_update[:first_name] = args[:first_name].strip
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
        to_update[:last_name] = args[:last_name].strip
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
             .where.not(id: partner.pfm_user.id)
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

      if args[:phone_number].present? &&
           args[:phone_number] != current_user.phone_number
        if PfmUser
             .where(phone_number: args[:phone_number])
             .where.not(id: partner.pfm_user.id)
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

      partner.pfm_user.update(to_update) if to_update.keys.size > 0

      if args_includes_address?(args) &&
           args[:skip_address_verify].to_s != 'true'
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
        verified =
          Address::Verifier.new(
            street_address_one:
              (args[:street_address_1] || args[:street_address1]),
            city: args[:city],
            state: args[:state],
            zipcode: args[:zipcode]
          ).verified?

        if !verified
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
           args[:mailing_skip_address_verify].to_s != 'true'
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

      profile_args = args
      if args[:legal_first_name]&.strip&.present?
        profile_args[:legal_first_name] = args[:legal_first_name].strip
      end

      updater = Users::ProfileUpdater.new(user: partner, params: profile_args)
      updater.process
      partner.reload

      return OpenStruct.new(user: partner, errors: [])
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

    def validation_error(args)
      unless current_user.partner
        return(
          OpenStruct.new(
            user: nil,
            errors: [error_response('user', 'must have a partner')]
          )
        )
      end

      if current_user.partner.last_person_application_external_id
        return(
          OpenStruct.new(
            user: nil,
            errors: [error_response('user', 'cannot do this')]
          )
        )
      end

      if args[:first_name]
        unless args[:first_name].gsub(/[^A-Za-z\s\&,'-]/, '') ==
                 args[:first_name]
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
        unless args[:last_name].gsub(/[^A-Za-z\s\&,'-]/, '') == args[:last_name]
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

      if args[:legal_first_name]&.present?
        unless valid_name?(args[:legal_first_name])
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

      %i[date_of_birth].map do |f|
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
