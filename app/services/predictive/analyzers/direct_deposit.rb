module Predictive
  module Analyzers
    class DirectDeposit
      RANGE_DAYS_AGO = 90

      attr_reader :account

      def initialize(account:)
        @account = account
      end

      def trans
        account.trans.credit.where(
          occurred_at: RANGE_DAYS_AGO.days.ago..Time.now.utc
        )
      end

      def process
        learn_paychecks
      end

      def learn_paychecks
        paychecks = Tran.where(original_category: 'paycheck').credit
        freq = {}
        paychecks.map do |t|
          if freq.has_key?(t.name.downcase)
            freq[t.name.downcase] = freq[t.name.downcase] + [t]
          else
            freq[t.name.downcase] = [t]
          end
        end

        freq.map do |name, trans|
          next if PredictionItem.where(source: trans).exists?

          if trans.length > 1
            amounts = trans.map(&:amount_in_cents)
            if amounts.uniq.length > 1
              t = trans.sort_by(&:amount_in_cents).last
              PredictionItem.create(
                source: t,
                account: account,
                confidence_score: 100 / trans.length,
                amount_in_cents: t.amount_in_cents,
                amount_type: 'credit',
                code: 'paycheck'
              )
            else
              t = trans.last
              PredictionItem.create(
                source: t,
                account: account,
                confidence_score: 100,
                amount_in_cents: t.amount_in_cents,
                amount_type: 'credit',
                code: 'paycheck'
              )
            end
          elsif trans.length == 1
            t = trans.first
            PredictionItem.create(
              source: t,
              account: account,
              confidence_score: 100,
              amount_in_cents: t.amount_in_cents,
              amount_type: 'credit',
              code: 'paycheck'
            )
          end
        end
      end
    end
  end
end
