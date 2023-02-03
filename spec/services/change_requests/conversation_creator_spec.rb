require 'rails_helper'

RSpec.describe ChangeRequests::ConversationCreator do
  let(:admin) { create :admin }
  let(:user) { create :user }
  let(:request) { create :info_change_request, user: user }
  let(:convo_subject) { 'ADDRESS CHANGERONI' }
  let(:body) { "It's important to keep addresses up to date" }

  subject do
    described_class.new(
      request: request,
      body: body,
      subject: convo_subject,
      creator: creator
    )
  end

  describe '#process' do
    let(:creator) { user }
    it 'creates the conversation' do
      expect { subject.process }.to(
        change { request.reload.conversation }
          .from(nil)
          .to(
            an_object_having_attributes(
              subject: convo_subject,
              assigned_admin_id: nil,
              users: [user]
            )
          )
      )
      expect(request.conversation.comments).to contain_exactly(
        an_object_having_attributes(body: body, creator: user)
      )
    end

    context 'created by admin' do
      let(:creator) { admin }

      it 'creates the conversation' do
        expect { subject.process }.to(
          change { request.reload.conversation }
            .from(nil)
            .to(
              an_object_having_attributes(
                subject: convo_subject,
                assigned_admin_id: admin.id,
                users: [user]
              )
            )
        )
        expect(request.conversation.comments).to contain_exactly(
          an_object_having_attributes(body: body, creator: admin)
        )
      end
    end
  end
end
