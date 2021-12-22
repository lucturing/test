require 'rails_helper'

RSpec.describe Kyc::ManualReview::DocRequestReminder do
  let!(:user) { create(:user) }
  let!(:doc_req) { create(:documentation_request, user_id: user.id) }

  subject { described_class.new(doc_req) }

  describe '#process' do
    let(:template_id) { 123 }
    let(:manual_review_folder_id) { 456 }
    let(:user_folder_id) { 789 }
    let(:folder_resp) { build :box_api_response, body: { id: user_folder_id } }
    let(:file_req_resp) do
      build :box_api_response, body: { url: 'request_url' }
    end

    before do
      stub_const("#{described_class.name}::TEMPLATE_REQUEST_ID", template_id)
      stub_const(
        "#{described_class.name}::PARENT_FOLDER_ID",
        manual_review_folder_id
      )

      allow_any_instance_of(Vault::Adapters::Box).to receive(:post).and_return(
        folder_resp,
        file_req_resp
      )
    end

    it 'resends the documentation request mailer' do
      doc_req.update(sent_at: 1.days.ago)
      expect(subject.process).to eq true
      expect(DocumentationRequestMailer.application_manual_review).to receive(
        :deliver
      )
    end

    it 'fails if the doc req was never initially sent' do
      expect(subject.process).to eq false
    end

    it 'fails if the doc req has already been resent' do
      doc_req.update(reminder_sent_at: 1.hours.ago)
      expect(subject.process).to eq false
    end
  end
end
