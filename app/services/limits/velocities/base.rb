module Limits
  module Velocities
    class Base
      NSF = { amount_in_cents: 'NSF' }
      attr_reader :account,
                  :errors,
                  :velocities,
                  :from,
                  :process_now,
                  :ignored_object_ids,
                  :include_full_available_account_balance,
                  :user

      def initialize(
        account:,
        process_now: false,
        from: nil,
        ignored_object_ids: [],
        include_full_available_account_balance: false,
        user: nil
      )
        @account = account
        @process_now = process_now
        @from = from || account
        @errors = []
        @ignored_object_ids = ignored_object_ids
        @include_full_available_account_balance =
          include_full_available_account_balance
        @user = user
        @velocities = {}
      end

      def validate_amount(amount_in_cents:, process_on:)
        raise Exception.new("#{self.class} needs to implement #validate_amount")
      end

      def validate_sufficient_balance(amount_in_cents:)
        if from_balance_in_cents < amount_in_cents
          @errors << { amount_in_cents: 'NSF' }
        end
      end

      def internal_validate_amount(amount_in_cents:, process_on:, limit_type:)
        velocities(process_on: process_on).map do |period, amt|
          if !account && user
            sample_risk =
              if user
                   .accounts
                   .pluck(:risk_score)
                   .compact
                   .include?(Accounts::RiskUpdater::LOWEST_RISK)
                Accounts::RiskUpdater::LOWEST_RISK
              else
                Accounts::RiskUpdater::STANDARD_RISK
              end
            limit =
              Bank.default_bank.try(
                "#{sample_risk}_#{period}_#{limit_type}_limit".to_sym
              ) || 0

            if amount_in_cents.abs > limit
              @errors << { "#{period}": 'Exceeds the current limit' }
            end
            next
          end

          lre =
            account.limit_restrictions.find_by(
              period: period,
              limit_type: limit_type
            )

          unless lre
            msg =
              "Account has no limit restriction for #{period} period for #{limit_type}"
            @errors << { account: msg }
            ErrorLog.create(
              location: "#{self.class}#validate_amount",
              message: msg,
              data: {
                account_id: account.id,
                amount_in_cents: amount_in_cents,
                process_on: process_on
              },
              source: account
            )
            next
          end
          if amt + amount_in_cents.abs > lre.amount_in_cents
            @errors << { "#{period}": 'Exceeds the current limit' }
          end
        end
        @errors
      end

      def velocities(process_on:)
        return @velocities if @velocities.keys.present?
        LimitRestriction::VALID_PERIODS.map do |period|
          range =
            if period == 'day'
              (process_on - 1.day)..process_on
            elsif period == 'week'
              (process_on - 7.day)..process_on
            elsif period == 'month'
              (process_on - 30.day)..process_on
            end

          @velocities[period] = records(range: range).sum(&:amount_in_cents)
        end
        @velocities
      end

      def from_balance_in_cents
        @from_balance_in_cents ||=
          if process_now && from.is_a?(Account)
            bal_presenter = Accounts::BalancePresenter.new(account: account)
            if include_full_available_account_balance
              bal_presenter.balance
            else
              bal_presenter.available_checking_balance
            end
          elsif from.is_a?(Account)
            Accounts::BalancePresenter.new(account: account).balance
          elsif process_now && from.is_a?(Subaccount)
            from.balance_in_cents
          elsif from.is_a?(Subaccount)
            Accounts::BalancePresenter.new(account: account).balance
          else
            0
          end
      end
    end
  end
end
