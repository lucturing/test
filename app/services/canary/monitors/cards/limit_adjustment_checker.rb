module Canary
  module Monitors
    module Cards
      class LimitAdjustmentChecker
        def process
          return true if maladjusted.empty?

          # Escalations::Sre.notify(
          #   "#{maladjusted.count} eligible cards have not had $0 limits removed",
          #   { ids: maladjusted.pluck(:id) }
          # )

          msg =
            "Hey Admin,<br />There are #{
              maladjusted.count
            } eligible cards that have not had $0 limits removed:<br /><ul>"
          maladjusted.map do |card|
            msg += "<li>Card ID: #{card.id} (Account #{card.account_id})</li>"
          end
          msg += '</ul>'

          Escalations::Email.notify(
            issue_type: 'Virtual Card limits need adjusting',
            message: msg
          )

          ErrorLog.create(
            data: {
              ids: maladjusted.pluck(:id)
            },
            location: self.class.name,
            message: 'Virtual Card limits need adjusting'
          )
        end

        private

        def maladjusted
          @maladjusted ||=
            base_query
              .where(account: { initially_funded_at: range_start..range_end })
              .or(
                base_query.where(
                  account: {
                    first_direct_deposit_at: range_start..range_end
                  }
                )
              )
        end

        def base_query
          Card
            .virtual
            .activated
            .joins(:account, :limit_restrictions)
            .where(
              account: {
                status: 'open'
              },
              limit_restrictions: {
                period: LimitRestriction::PERIOD_DAY,
                amount_in_cents: 0
              }
            )
        end

        def range_start
          (Time.current - 4.days).beginning_of_day
        end

        def range_end
          14.hours.ago
        end
      end
    end
  end
end
