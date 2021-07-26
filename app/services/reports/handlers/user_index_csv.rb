require 'csv'

module Reports
  module Handlers
    class UserIndexCsv
      include MathHelper
      include ApplicationHelper
      attr_reader :report
      delegate :generation_date, to: :report

      def initialize(report:)
        @report = report
      end

      def csv_data
        return @data if @data
        @data = [header]
        users.find_each do |user|
          @data <<
            UserIndexRow
              .new(user: user, generation_date: generation_date)
              .to_h
              .values
        end
        @data
      end

      def generate_csv_file
        File.open(file_path, 'wb') do |f|
          f << header.to_csv
          users.find_each do |user|
            f <<
              UserIndexRow
                .new(user: user, generation_date: generation_date)
                .to_h
                .values
                .to_csv
          end
        end
      end

      def header
        UserIndexRow
          .new(
            user: User.new(pfm_user: PfmUser.new),
            generation_date: generation_date
          )
          .to_h
          .keys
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
          file: File.open(file_path),
          report: report
        ).process
      end

      private

      def file_name
        @file_name ||=
          "#{report.name}-#{generation_date.to_date}-#{Time.now.utc.to_i}"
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
