require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Admin::ConversationFilterCounts do
  let!(:user) { create(:user) }
  let!(:user2) { create(:user) }
  let!(:admin) { create(:admin) }
  let(:ctx) { { current_admin: admin } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  let(:resolve) { subject.resolve }

  let!(:convo) do
    create(:conversation, helpdesk: true, code: Conversation::SUPPORT_CODE)
  end

  let!(:convo2) do
    create(:conversation, helpdesk: true, code: Conversation::SUPPORT_CODE)
  end

  context 'without an authenticated admin' do
    let(:ctx) { { current_admin: nil } }

    it 'returns nil' do
      expect(resolve).to eq nil
    end
  end
end
