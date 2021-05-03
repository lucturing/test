require 'csv'

module Reports
  module Handlers
    class ToplineHealthCheckCsv
      include MathHelper
      include ApplicationHelper
      attr_reader :report
      delegate :generation_date, to: :report

      def initialize(report:)
        @report = report
      end

      def csv_data
        return @data if @data
        @data = [header] + ToplineHealthCheck.new(report: report).data
        @data
      end

      def generate_csv_file
        File.open(file_path, 'wb') do |f|
          f << header.to_csv
          ToplineHealthCheck.new(report: report).data.map do |row|
            f << row.to_csv
          end
        end
      end

      def header
        [
          'Metric',
          'Definition',
          'Yesterday',
          'Past 7 days',
          'Prior Week',
          'WoW Delta',
          'Past 30 days',
          'MoM delta'
        ]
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

      private

      def file_name
        @file_name ||=
          "#{report.name}-#{generation_date.to_date}-#{Time.now.utc.to_i}"
      end

      def file_path
        @file_path ||= "#{Rails.root}/tmp/#{file_name}.csv"
      end
    end
  end
end
