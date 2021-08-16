require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::Admin::CreateCxComplaint do
  let!(:admin) { create(:admin) }
  let!(:account) { create(:account) }
  let!(:primary_user) { account.users.first }
  let!(:secondary_user) { account.users.last }

  let!(:convo) { create(:conversation) }
  let!(:user_conversation) do
    convo.user_conversations.create(user: primary_user)
  end

  let(:context) { { current_admin: admin } }
  let(:subject) do
    described_class.new(object: nil, context: context, field: nil)
  end

  let(:resolve) do
    subject.resolve(
      user_ids: [primary_user.id, secondary_user.id],
      creator_id: admin.id,
      conversation_id: convo.id,
      date_of_complaint: Date.current,
      description: 'description',
      resolution: 'resolution',
      tag: 'tag',
      sub_tag: 'sub_tag',
      status: 'status',
      cx_lead: 'Sam'
    )
  end

  describe '#resolve' do
    it 'requires arguments' do
      expect { subject.resolve }.to raise_error ArgumentError
    end

    context 'without an authenticated admin' do
      let(:context) { { current_admin: nil } }
      it 'returns an error' do
        expect(resolve).to eq OpenStruct.new(
             cx_complaint: nil,
             errors: [path: %w[attributes admin], message: 'must be signed in']
           )
      end
    end
  end
end
