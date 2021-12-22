require 'rails_helper'

RSpec.describe Kyc::ManualReview::DocRequestReminder do
  let!(:user) { create(:user) }
  let!(:doc_req) { create(:documentation_request, user_id: user.id) }

  subject { described_class.new(doc_req) }

  let(:process) { subject.process }

  describe '#process' do
    it 'resends the documentation request mailer' do
      doc_req.update(sent_at: 1.days.ago)
      doc_mailer_double = double('hi im mail', deliver: :true)
      expect(DocumentationRequestMailer).to receive(:application_manual_review)
        .with(user: user, doc_req: doc_req, reminder: true)
        .and_return(doc_mailer_double)
      expect(doc_mailer_double).to receive(:deliver)
      process
    end

    it 'fails if the doc req was never initially sent' do
      expect(
        DocumentationRequestMailer
      ).to_not receive :application_manual_review
      process
    end

    it 'fails if the doc req has already been resent' do
      doc_req.update(reminder_sent_at: 1.hours.ago)
      expect(
        DocumentationRequestMailer
      ).to_not receive :application_manual_review
      process
    end
  end
end
