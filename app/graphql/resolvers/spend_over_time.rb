module Resolvers
  class SpendOverTime < BaseResolver
    type Types::SpendOverTimeType, null: true

    argument :from, String, required: false
    argument :to, String, required: false
    argument :account_id, ID, required: false

    def resolve(
      from: 6.days.ago.beginning_of_day.strftime('%Y-%m-%d'),
      to: Time.now.utc.strftime('%Y-%m-%d'),
      account_id: nil
    )
      unless current_user
        return(
          OpenStruct.new(
            segments: [], errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      account =
        if account_id
          current_user.accounts.find_by(id: account_id)
        else
          current_user.main_account
        end
      unless account
        return(
          OpenStruct.new(
            segments: [],
            errors: [error_response('account_id', 'must be a valid account')]
          )
        )
      end

      from_date =
        begin
          Date.parse(from).beginning_of_day
        rescue StandardError
          Time.now.utc.beginning_of_day
        end
      to_date =
        begin
          Date.parse(to).end_of_day
        rescue StandardError
          Time.now.utc.end_of_day
        end

      d = from_date.beginning_of_day
      segments = []
      while d <= to_date
        trans =
          ::Transactions::FilteredQuery.new(
            user: current_user, from: d, to: d.end_of_day
          ).transactions.where(account_id: account.id).debit
        # exclude non-TP transactions as those would be books which are just money allocation
        trans = trans.where.not(tp_id: nil)
        amount_in_cents = trans.sum(:amount_in_cents).to_i
        segments <<
          { date: d.strftime('%Y-%m-%d'), amount_in_cents: amount_in_cents }
        d += 1.day
      end

      OpenStruct.new(segments: segments, errors: [])
    end
  end
end
