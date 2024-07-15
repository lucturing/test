module Canary
  module Monitors
    module Transfers
      class FailedSubmitChecker
        attr_reader :service

        def initialize(service: nil)
          @service = service
        end

        def failed
          @failed ||=
            Transfer
              .where(process_on: Date.current, from_type: 'Counterparty')
              .or(
                Transfer.where(
                  process_on: Date.current,
                  to_type: 'Counterparty'
                )
              )
              .where('created_at < ?', Time.current.beginning_of_day)
              .where(tp_id: nil, service: service || Transfer::SERVICES)
              .where.not(status: 'canceled')
              .where.not(provider: Transfer::ASTRA_KEY)
        end

        def process
          return true if failed.empty?

          Escalations::Sre.notify(
            "#{failed.count} transfers failed to submit",
            { ids: failed.pluck(:id) }
          )

          msg =
            "Hey Admin,<br />There are #{
              failed.count
            } transfers(s) that failed to submit:<br /><ul>"
          failed.map do |xfer|
            msg +=
              "<li>Creator ID: #{xfer.creator_id} with Transfer ID ##{
                xfer.id
              }<li>"
          end

          Escalations::Email.notify(
            issue_type: 'Transfer Failure to Submit',
            message: msg
          )

          ['<br />', '<ul>', '</ul>', '<li>', '</li>'].map do |to_remove|
            msg.gsub!(to_remove, "\n")
          end

          Escalations::Slack.notify(msg, channel: :eng)
          ErrorLog.create(
            data: {
              ids: failed.pluck(:id)
            },
            location: self.class.name,
            message: 'Transfers failed to submit',
            no_notify: true
          )
        end
      end
    end
  end
end
