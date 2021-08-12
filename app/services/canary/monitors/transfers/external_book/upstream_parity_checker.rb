module Canary
  module Monitors
    module Transfers
      module ExternalBook
        class UpstreamParityChecker
          def comparison_range
            5.days.ago.to_date..Date.current
          end

          def upstream_records_for(bank_client)
            Vault::Client
              .new(context: bank_client)
              .book_api
              .where(from: comparison_range.first, to: comparison_range.last)
          end

          def local_records
            Transfer.where(
              created_at: comparison_range,
              provider: Transfer::BOOK_KEY
            )
          end

          def process
            missing_set = {}
            Vault::Client::ALL_CLIENTS.map do |bank_client|
              remote_records =
                upstream_records_for(bank_client).map { |r| OpenStruct.new(r) }
              missing_set[bank_client] =
                remote_records.map(&:id) - local_records.pluck(:tp_id)
            end

            return true if missing_set.values.flatten.empty?

            msg =
              "Hey Admin,<br />There's a parity mismatch in external book transfers between us and the banks:<br /><ul>"

            missing_set.map do |bank_client, missing_ids|
              missing_ids.map do |id|
                msg += "<li>Book ID: #{id} from #{bank_client}<li>"
              end
            end

            Escalations::Email.notify(
              issue_type: 'External Book Transfer(s) Missing',
              message: msg,
              severity: :high
            )

            ErrorLog.create(
              data: missing_set,
              location: self.class.name,
              message: 'Book parity mismatch',
              no_notify: true
            )
          end
        end
      end
    end
  end
end
