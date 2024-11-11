require 'rails_helper'

RSpec.describe Kyc::ManualReview::ConversationCreator do
  let(:doc_req) do
    create :documentation_request,
           requested_documents: ['**A picture of your dog**']
  end
  let!(:account_application) do
    create :account_application, person_applications: [doc_req.source]
  end
  subject { described_class.new(doc_req:) }

  describe '#process' do
    let!(:category) { create :conversation_category, name: 'Manual Review' }

    it 'creates a conversation' do
      expect { subject.process }.to change { Conversation.count }.by(1)
    end

    it 'creates a conversation with the right attributes' do
      subject.process
      expected_body = <<~BODY
        Before we can open your Zeta Joint Account, it looks like we need a little more documentation.

        Please send us the all of the documents below to review so we can complete your application:

        **A picture of your dog**

        Feel free to reply to this message if you need any help.
      BODY
      expect(doc_req.reload.conversation).to have_attributes(
        users: [doc_req.user],
        subject: 'COMPLETE YOUR APPLICATION',
        source: doc_req,
        source_type: 'DocumentationRequest'
      )
      expect(doc_req.reload.conversation.conversation_categories).to contain_exactly(category)
      expect(doc_req.reload.conversation.comments.first).to have_attributes(
        body: expected_body,
        creator: Admin.system_account
      )
    end
  end
end
