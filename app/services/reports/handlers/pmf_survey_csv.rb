require 'csv'
require 'tempfile'

module Reports
  module Handlers
    class PmfSurveyCsv
      include ApplicationHelper
      attr_reader :report

      delegate :generation_date, to: :report

      def initialize(report:)
        @report = report
      end

      def process
        upload_file
        if report.reload.output_url.present?
          report.update(processed_at: Time.now.utc)
        else
          Sentry.capture_message(
            "report ##{report.id} could not finish processing"
          )
        end
      end

      def csv_data
        @csv_data ||= generate_csv
      end

      private

      def generate_csv
        CSV.generate do |csv|
          csv << header
          responses.each do |r|
            csv <<
              [
                r.created_at.to_s(:long),
                r.user.email,
                *r.results.map { |q| q['answer'] },
                r.user.accounts.any?(&:has_direct_deposit?),
                has_recurring_xfer?(r.user),
                avg_card_spend(r.user)
              ]
          end
        end
      end

      def header
        [
          'Submission Date',
          'Email',
          *pmf_questions,
          'Has direct deposit?',
          'Has recurring transfer?',
          'Average card spend'
        ]
      end

      def upload_file
        SecureFiles::AdminReportUploader.new(file: temp_file, report:)
                                        .process
      end

      def pmf_questions
        responses.first&.results&.map { |response| response['prompt'] }
      end

      def responses
        @responses ||=
          SurveyResponse.includes(user: { accounts: :trans }).pmf_1.where.not(
            results: {}
          ).where.not(results: nil).where(
            created_at: start_date.beginning_of_day..end_date.end_of_day
          ).order(created_at: :asc)
      end

      def end_date
        report.generation_date
      end

      def start_date
        end_date - 7.days
      end

      def has_recurring_xfer?(user)
        RecurringTransfer.where(to_type: 'Account', to: user.account_ids).or(
          RecurringTransfer.where(from_type: 'Account', from: user.account_ids)
        ).exists?
      end

      def avg_card_spend(user)
        average =
          Tran.where(account_id: user.account_ids).where(type_source: 'card')
              .where('amount_in_cents > 0').average(:amount_in_cents)
        cents_to_dollars_string average
      end

      def temp_file
        @temp_file ||=
          Tempfile.new(
            "#{report.name}-#{generation_date.to_date}-#{Time.current.to_i}"
          ).tap { |file| file.write(csv_data) }
      end
    end
  end
end
