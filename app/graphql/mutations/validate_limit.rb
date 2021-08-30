module Mutations
  class ValidateLimit < BaseMutation
    description 'Check if an amount for a type is within the users limit'
    argument :source_id,
             ID,
             required: true,
             description: "ID of the 'source' object to validate"
    argument :source_type,
             String,
             required: true,
             description: "The type of the 'source' object to validate"
    argument :limit_type,
             Types::Enum::LimitType,
             required: true,
             description: 'The type of limit to check, e.g. wire, ach, card'
    argument :amount_in_cents,
             Int,
             required: true,
             description: 'The amount to validate against the limit'
    argument :date,
             GraphQL::Types::ISO8601Date,
             required: false,
             description: 'The date to validate the limit for'
    argument :to_id,
             ID,
             required: false,
             description:
               "The id of the 'to' object. - required for for ach types"
    argument :to_type,
             String,
             required: false,
             description:
               "The type of the 'to' object. - required for ach types"

    field :errors, [Types::ErrorType], null: true

    def resolve(
      source_id:,
      source_type:,
      limit_type:,
      date: Date.current.iso8601,
      amount_in_cents:,
      to_id: nil,
      to_type: nil
    )
      unless current_user
        return(
          OpenStruct.new(errors: [error_response('user', 'must be signed in')])
        )
      end

      source =
        if source_type == 'Counterparty'
          current_user.counterparties.find_by(id: source_id)
        elsif source_type == 'Account'
          current_user.accounts.find_by(id: source_id)
        end

      unless source
        return(
          OpenStruct.new(
            errors: [error_response('source_id', 'could not be found')]
          )
        )
      end

      if limit_type == 'ach'
        unless to_id
          return(
            OpenStruct.new(
              errors: [
                error_response(
                  'to_id',
                  'must be present for ach limit checking'
                )
              ]
            )
          )
        end

        unless to_type
          return(
            OpenStruct.new(
              errors: [
                error_response(
                  'to_type',
                  'must be present for ach limit checking'
                )
              ]
            )
          )
        end

        to =
          if to_type == 'Counterparty'
            current_user.counterparties.find_by(id: to_id)
          elsif to_type == 'Account'
            current_user.accounts.find_by(id: to_id)
          end

        unless to
          return(
            OpenStruct.new(
              errors: [error_response('to_id', 'could not be found')]
            )
          )
        end
      end

      real_limit_type =
        if limit_type == 'ach'
          source.is_a?(Account) ? 'ach_credit' : 'ach_debit'
        else
          limit_type
        end

      checker =
        Limits::Checker.new(
          source: source,
          to: to,
          limit_type: real_limit_type,
          date: Date.parse(date),
          amount_in_cents: amount_in_cents
        )

      return(
        OpenStruct.new(
          errors:
            checker.errors.map do |err|
              error_response(err.keys[0].to_s, err.values[0])
            end
        )
      )
    end
  end
end
