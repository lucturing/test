module Canary
  module Monitors
    module CheckDeposits
      class StalledChecker
        def stalled
          @stalled ||=
            CheckDeposit
              .where(
                created_at: 8.days.ago.beginning_of_day..8.days.ago.end_of_day
              )
              .where.not(tp_status: %w[sent error returned canceled_OCR])
              .where(transaction_appeared_at: nil)
              .where.not(id: CanaryIgnore.check_deposits.pluck(:object_id))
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
            issue_type: 'Check Deposit Stalled',
            message: msg
          )
          Escalations::Cx.notify(
            summary: msg,
            data: {
              check_ids: stalled.map(&:id)
            }
          )
          Escalations::Slack.notify(msg, channel: :cx)

          ErrorLog.create(
            data: {
              ids: stalled.pluck(:id)
            },
            location: self.class.name,
            message: 'Check Deposits status stalled'
          )
        end
      end
    end
  end
end
