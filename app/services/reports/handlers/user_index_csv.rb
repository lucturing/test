module Reports
  module Handlers
    class UserIndexCsv
      attr_reader :report

      def initialize(report:)
        @report = report
      end

      def process
        data = [header]
        User.where(user_type: 'primary').find_each do |user|
          data << row_data_for(user)
        end
        file_name = "#{report.name}-#{Time.now.utc.to_id}.csv"
        CSV.open("#{Rails.root}/tmp/#{file_name}.csv", 'wb') { csv << data }
        SecureFiles::AdminReportUploader.new(
          file: File.open("#{Rails.root}/tmp/#{file_name}.csv"), report: report
        )
        if report.reload.output_url.present?
          report.update(processed_at: Time.now.utc)
        else
          Raven.capture_message(
            "report ##{report.id} could not finish processing"
          )
        end
      end

      def header
        %w[
          ID
          FName
          LName
          Email
          PartnerID
          PartnerFName
          PartnerLName
          PartnerEmail
          AccountStatus
        ]
      end

      def row_data_for(user)
        account = user.main_account
        account_app = user.account_applications.last
        [
          user.id,
          user.first_name,
          user.last_name,
          user.email,
          user.partner&.id,
          user.partner&.first_name,
          user.partner&.last_name,
          user.partner&.email
        ]
      end
    end
  end
end
