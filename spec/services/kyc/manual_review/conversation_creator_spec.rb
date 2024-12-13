require 'rails_helper'

RSpec.describe Kyc::ManualReview::ConversationCreator do
  let(:doc_req) do
    create :documentation_request,
           requested_documents: ['**A picture of your dog**']
  end
  let(:person_application) { doc_req.source }
  let!(:account_application) do
    create :account_application, person_applications: [person_application]
  end
  subject { described_class.new(person_application:) }

  describe '#process' do
    let!(:category) { create :conversation_category, name: 'Manual Review' }

    it 'creates a conversation' do
      expect { subject.process }.to change { Conversation.count }.by(1)
    end

    it 'creates a conversation with the right attributes' do
      subject.process
      expected_body = <<~BODY
        Before we can open your Zeta Joint Account, it looks like we need a little more documentation.

        **A picture of your dog**

        Feel free to reply to this message if you need any help.
      BODY
      expect(person_application.reload.conversation).to have_attributes(
        users: [person_application.user],
        subject: 'COMPLETE YOUR APPLICATION',
        source: person_application,
        source_type: 'PersonApplication'
      )
      expect(person_application.conversation.conversation_categories).to contain_exactly(category)
      expect(person_application.conversation.comments.first).to have_attributes(
        body: expected_body,
        creator: Admin.system_account
      )
    end
  end
end
