require 'csv'

module Reports
  module Handlers
    class FeesCsv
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
        internal_adjustments.find_each do |ia|
          @data <<
            FeeRow.new(ia: ia, generation_date: generation_date).to_h.values
        end
        @data
      end

      def generate_csv_file
        File.open(file_path, 'wb') do |f|
          f << header.to_csv
          internal_adjustments.find_each do |ia|
            f <<
              FeeRow
                .new(ia: ia, generation_date: generation_date)
                .to_h
                .values
                .to_csv
          end
        end
      end

      def header
        FeeRow
          .new(ia: InternalAdjustment.new, generation_date: generation_date)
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

      def internal_adjustments
        @ias ||=
          InternalAdjustment.where(
            processing_completed_at:
              generation_date.beginning_of_month..generation_date.end_of_month
          )
      end
    end
  end
end
