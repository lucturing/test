module Predictive
  module Analyzers
    class AccountDirectDeposit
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
        paychecks =
          account.trans.real.not_hold.where(original_category: 'paycheck')
            .credit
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
          confidence_score = 100
          tx = nil
          if trans.length > 1
            amounts = trans.map(&:amount_in_cents)
            if amounts.uniq.length > 1
              tx = trans.sort_by(&:amount_in_cents).last
              confidence_score = 100 / trans.length
            else
              tx = trans.last
            end
          elsif trans.length == 1
            tx = trans.first
          end

          if tx
            PredictionItem.create(
              source: tx,
              account: account,
              confidence_score: confidence_score,
              amount_in_cents: tx.amount_in_cents,
              amount_type: 'credit',
              code: 'paycheck',
              meta: { type: 'recurring' }
            )
          end
        end
      end
    end
  end
end
