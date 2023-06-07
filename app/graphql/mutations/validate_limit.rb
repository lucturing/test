module Mutations
  class ValidateLimit < BaseMutation
    description 'Check if an amount for a type is within the users limit'
    argument :from_id,
             ID,
             required: true,
             description: "ID of the 'source' object to validate"
    argument :from_type,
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
      from_id:,
      from_type:,
      limit_type:,
      date: Date.current,
      amount_in_cents:,
      to_id: nil,
      to_type: nil
    )
      unless current_user
        return(
          OpenStruct.new(errors: [error_response('user', 'must be signed in')])
        )
      end

      from =
        if from_type == 'Counterparty'
          current_user.counterparties.find_by(id: from_id) ||
            Counterparty
              .where(creator_id: current_user.me_and_partners.map(&:id))
              .find_by(id: from_id)
        elsif from_type == 'Account'
          current_user.accounts.find_by(id: from_id)
        elsif from_type.in? %w[Goal BillReserve]
          current_user.subaccounts.find_by(id: from_id)
        end

      unless from
        return(
          OpenStruct.new(
            errors: [
              error_response(
                'from_id',
                'Sorry, there was a problem checking your limit from that account. Please contact your concierge if the problem persists.'
              )
            ]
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
                  'You must select where the money is going to first.'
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
                  'You must select where the money is going to first.'
                )
              ]
            )
          )
        end

        to =
          if to_type == 'Counterparty'
            current_user.counterparties.find_by(id: to_id) ||
              Counterparty
                .where(creator_id: current_user.me_and_partners.map(&:id))
                .find_by(id: to_id)
          elsif to_type == 'Account'
            current_user.accounts.find_by(id: to_id)
          elsif to_type.in? %w[Goal BillReserve]
            current_user.subaccounts.find_by(id: to_id)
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
          from.is_a?(Counterparty) ? 'ach_debit' : 'ach_credit'
        elsif limit_type == 'check_deposit'
          'mrdc'
        elsif limit_type == 'check'
          'check_issue'
        else
          limit_type
        end

      transfer_date = date.is_a?(String) ? Date.parse(date) : date
      checker =
        Limits::Checker.new(
          from: from,
          to: to,
          limit_type: real_limit_type,
          date: transfer_date,
          process_now: transfer_date <= Date.current,
          amount_in_cents: amount_in_cents,
          user: current_user
        )

      log_event(
        name: 'user-initiated-limit-check',
        source: self.class,
        data: {
          from_id: from_id,
          from_type: from_type,
          limit_type: limit_type,
          date: date,
          amount_in_cents: amount_in_cents,
          to_id: to_id,
          to_type: to_type
        }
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
