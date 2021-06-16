module Canary
  module Monitors
    module CheckDeposits
      class UpstreamParityChecker
        def comparison_range
          [5.days.ago.to_date, Date.today]
        end

        def upstream_records_for(bank_client)
          Vault::Client.new(context: bank_client).check_deposit_api.where(
            from: comparison_range[0], to: comparison_range[1]
          )
        end

        def local_records
          CheckDeposit.where(
            created_at: comparison_range[0]..comparison_range[1]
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
            "Hey Admin,<br />There's a parity mismatch in check deposits between us and the banks:<br /><ul>"

          missing_set.map do |bank_client, missing_ids|
            missing_ids.map do |id|
              msg += "<li>Check Deposit ID: #{id} from #{bank_client}<li>"
            end
          end

          Escalations::Email.notify(
            issue_type: 'Check Deposit(s) Missing',
            message: msg,
            severity: :high
          )

          ErrorLog.create(
            data: missing_set,
            location: 'Canary::Monitors::CheckDeposits::UpstreamParityChecker',
            message: 'Check Deposits parity mismatch',
            no_notify: true
          )
        end
      end
    end
  end
end
