# each column should have:
# convo participant(who messaged - CX or user name)
# Date/time of message
# message

# For images insert: {User} uploaded an image.
# Leverage Report generator to create this CSV.

require 'csv'

module Reports
  module Handlers
    class ConversationExport
      REPORT_NAME = 'conversation_export'.freeze
      HEADERS = %w[Timestamp Participant Message].freeze

      attr_reader :report, :convo

      delegate :generation_date, to: :report

      def initialize(report: nil)
        @report = report
        @convo =
          Conversation.find_by(id: report.params&.fetch('conversationId', nil))
      end

      def process
        if convo.blank?
          Sentry.capture_message(
            'Could not generate report, Conversation not found',
            { id: report.id, params: report.params }
          )
          return false
        end

        upload_file
        if report.reload.output_url.present?
          report.update(processed_at: Time.current)
        else
          Sentry.capture_message(
            'Report could not finish processing',
            { id: report.id }
          )
        end
      end

      def csv
        @csv ||=
          CSV.generate do |csv|
            csv << HEADERS
            convo
              .comments
              .order(created_at: :asc)
              .each do |comment|
                creator_name =
                  if comment.creator.is_a?(Admin)
                    "#{comment.creator.name} (CX)"
                  else
                    comment.creator.name
                  end
                body =
                  if comment.format == 'asset'
                    "#{comment.creator.name} uploaded an image."
                  else
                    comment.body
                  end

                csv << [comment.created_at, creator_name, body]
              end
          end
      end

      private

      def upload_file
        SecureFiles::AdminReportUploader.new(file: temp_file, report:)
                                        .process
      end

      def temp_file
        @temp_file ||=
          Tempfile
          .new(
            "#{report.name}-#{generation_date.to_date}-#{Time.current.to_i}"
          )
          .tap { |file| file.write(csv) }
      end
    end
  end
end
