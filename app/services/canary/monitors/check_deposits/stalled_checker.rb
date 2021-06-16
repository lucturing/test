module Canary
  module Monitors
    module CheckDeposits
      class StalledChecker
        attr_reader :stalled

        def initialize
          @stalled = find_stalled
        end

        def find_stalled
          CheckDeposit.for_canary_review.where(
            created_at: 5.days.ago.beginning_of_day..3.days.ago.end_of_day
          ).where.not(tp_status: %w[sent error])
        end

        def process
          return true if stalled.empty?

          Escalations::Sre.notify(
            "#{stalled.count} check deposits are stalled",
            { ids: stalled.pluck(:id) }
          )

          msg =
            "Hey Admin,<br />There are #{
              stalled.count
            } check deposits that are stalled:<br /><ul>"
          stalled.map do |ck|
            msg +=
              "<li>Creator ID: #{ck.creator_id} with Check Deposit ID ##{
                ck.id
              } (#{ck.tp_id}) submitted #{ck.created_at.iso8601} with status #{
                ck.tp_status
              }<li>"
          end

          Escalations::Email.notify(
            issue_type: 'Check Deposit Stalled', message: msg
          )

          ErrorLog.create(
            data: { ids: stalled.pluck(:id) },
            location: 'Canary::Monitors::CheckDeposits::StalledChecker',
            message: 'Check Deposits status stalled'
          )
        end
      end
    end
  end
end
