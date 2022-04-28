require 'rails_helper'

# This report is deprecated; PMF survey results are now located in Metabase reports
RSpec.describe Reports::Handlers::PmfSurveyCsv do
  # let(:admin) { create(:admin) }
  # let(:report) do
  #   Report.create(generation_date: Date.current, requester: admin)
  # end
  # let(:subject) { described_class.new(report: report) }
  # describe '#process' do
  #   let(:temp_file) { subject.send(:temp_file) }
  #   let(:processor) do
  #     instance_double('SecureFiles::AdminReportUploader', process: nil)
  #   end
  #   before do
  #     allow(SecureFiles::AdminReportUploader).to receive(:new)
  #       .with(file: temp_file, report: report)
  #       .and_return(processor)
  #   end
  #   it 'uploads the report to S3' do
  #     expect(SecureFiles::AdminReportUploader).to receive(:new)
  #       .with(file: temp_file, report: report)
  #       .and_return(processor)
  #     subject.process
  #   end
  #   it 'sets the processed_at timestamp on the report' do
  #     allow(processor).to receive(:process) {
  #       report.update!(output_url: 'real_url')
  #     }
  #     expect { subject.process }.to change { report.reload.processed_at }
  #   end
  #   it 'instruments an error if S3 upload is unsuccessful' do
  #     expect(Raven).to receive(:capture_message).with(
  #       "report ##{report.id} could not finish processing"
  #     )
  #     expect { subject.process }.to_not change { report.reload.processed_at }
  #   end
  # end
  # describe '#csv_data' do
  #   let(:user_with_dirdep) { create :user, :with_account }
  #   let(:user_with_card_tx) { create :user, :with_account }
  #   let(:user_with_rt) { create :user, :with_account }
  #   let!(:dd_tx) do
  #     create :tran,
  #            direct_deposit: :true,
  #            account: user_with_dirdep.accounts.first
  #   end
  #   let!(:card_tx) do
  #     create :tran,
  #            type_source: :card,
  #            amount_in_cents: 500,
  #            account: user_with_card_tx.accounts.first
  #   end
  #   let(:counterparty) { create :counterparty, creator: user_with_rt }
  #   let!(:recurring_transfer) do
  #     create :recurring_transfer,
  #            to: user_with_rt.accounts.first,
  #            creator: user_with_rt,
  #            from: counterparty
  #   end
  #   let!(:last_month_result) do
  #     create :survey_response,
  #            :with_results,
  #            created_at: 1.month.ago,
  #            user: user_with_rt
  #   end
  #   let!(:last_week_results) do
  #     create_list :survey_response,
  #                 2,
  #                 :with_results,
  #                 created_at: 8.days.ago,
  #                 user: user_with_dirdep
  #   end
  #   let!(:yesterday_results) do
  #     create_list :survey_response,
  #                 2,
  #                 :with_results,
  #                 created_at: 1.day.ago,
  #                 user: user_with_card_tx
  #   end
  #   let!(:dismissed) { create :survey_response, dismissed: true }
  #   let!(:blank) { create :survey_response, results: {} }
  #   let(:header_content) do
  #     [
  #       'Submission Date',
  #       'Email',
  #       'How would you feel if you could no longer use Zeta Joint Cards?',
  #       'What type of people do you think would most benefit from Zeta Joint Cards?',
  #       'What is the main benefit you receive from your app and/or card?',
  #       'How can we improve your shared banking experience?',
  #       'Has direct deposit?',
  #       'Has recurring transfer?',
  #       'Average card spend'
  #     ]
  #   end
  #   let(:actual) { CSV.parse(subject.csv_data) }
  #   context 'for today' do
  #     let(:expected) do
  #       [header_content] +
  #         yesterday_results.map do |resp|
  #           [
  #             resp.created_at.to_s(:long),
  #             resp.user.email,
  #             'Very disappointed',
  #             'Couples who wanna manage their money easy',
  #             'Easy management and visibility of funds',
  #             'Keep building cool features and improving android',
  #             'false',
  #             'false',
  #             '$5.00'
  #           ]
  #         end
  #     end
  #     it 'generates csv data' do
  #       expect(actual).to eq expected
  #     end
  #   end
  #   context 'for last week' do
  #     let(:report) do
  #       Report.create(generation_date: 7.days.ago, requester: admin)
  #     end
  #     let(:expected) do
  #       [header_content] +
  #         last_week_results.map do |resp|
  #           [
  #             resp.created_at.to_s(:long),
  #             resp.user.email,
  #             'Very disappointed',
  #             'Couples who wanna manage their money easy',
  #             'Easy management and visibility of funds',
  #             'Keep building cool features and improving android',
  #             'true',
  #             'false',
  #             '$0.00'
  #           ]
  #         end
  #     end
  #     it 'generates csv data' do
  #       expect(actual).to eq expected
  #     end
  #   end
  #   context 'for last month' do
  #     let(:report) do
  #       Report.create(generation_date: 1.month.ago, requester: admin)
  #     end
  #     let(:expected) do
  #       [
  #         header_content,
  #         [
  #           last_month_result.created_at.to_s(:long),
  #           last_month_result.user.email,
  #           'Very disappointed',
  #           'Couples who wanna manage their money easy',
  #           'Easy management and visibility of funds',
  #           'Keep building cool features and improving android',
  #           'false',
  #           'true',
  #           '$0.00'
  #         ]
  #       ]
  #     end
  #     it 'generates csv data' do
  #       expect(actual).to eq expected
  #     end
  #   end
  # end
end
