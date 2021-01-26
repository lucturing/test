require 'csv'
module Reports
  module Handlers
    class UserIndexCsv
      attr_reader :report

      def initialize(report:)
        @report = report
      end

      def csv_data
        return @data if @data
        @data = [header]
        users.find_each { |user| @data << row_data_for(user) }
        @data
      end

      def generate_csv_file
        File.open(file_path, 'wb') do |f|
          f << header.to_csv
          users.find_each { |user| f << row_data_for(user).to_csv }
        end
      end

      def process
        generate_csv_file
        upload_file
        if report.reload.output_url.present?
          report.update(processed_at: Time.now.utc)
        else
          Raven.capture_message(
            "report ##{report.id} could not finish processing"
          )
        end
      end

      def upload_file
        SecureFiles::AdminReportUploader.new(
          file: File.open(file_path), report: report
        ).process
      end

      def header
        [
          'ID',
          'FName',
          'LName',
          'Email',
          'Partner ID',
          'Partner FName',
          'Partner LName',
          'Partner Email',
          'Primary Sent Invite',
          'Account Status',
          'Relationship ID',
          'Partner Joined At',
          'Account Created At',
          'Account Funded At',
          'First Credited At',
          'First Debited At',
          'Has Bill Reserve',
          'Has Goals',
          'Has Transactions This Month'
        ]
      end

      def row_data_for(user)
        account = user.main_account
        account_app = user.account_applications.last
        has_current_trans =
          if account.present?
            account.trans.where.not(name: 'Savings Boost').where(
              occurred_at:
                Date.today.beginning_of_month..Date.today.end_of_month
            ).present?
          else
            false
          end

        [
          user.id,
          user.first_name,
          user.last_name,
          user.email,
          user.partner&.id,
          user.partner&.first_name,
          user.partner&.last_name,
          user.partner&.email,
          user.invitations.present?,
          user.account_applications[0]&.status,
          user.relationships.first&.id,
          user.partner&.created_at,
          account&.created_at,
          account&.initially_funded_at,
          account&.first_transaction_at,
          account&.first_debited_at,
          account&.bill_reserve_target_in_cents.to_i > 0,
          user.goals.present?,
          has_current_trans
        ]
      end

      private

      def file_name
        @file_name ||= "#{report.name}-#{Time.now.utc.to_i}"
      end

      def file_path
        @file_path ||= "#{Rails.root}/tmp/#{file_name}.csv"
      end

      def users
        @users ||= User.where(user_type: 'primary')
      end
    end
  end
end
