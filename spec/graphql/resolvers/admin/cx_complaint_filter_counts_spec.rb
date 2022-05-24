require 'rails_helper'
include GraphQL::TestHelpers

describe Resolvers::Admin::CxComplaintFilterCounts do
  let(:admin) { create(:admin) }
  let(:account) { create(:account) }
  let(:primary_user) { account.users.first }
  let(:secondary_user) { account.users.last }

  let(:ctx) { { current_admin: admin } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  let(:resolve) { subject.resolve }

  let!(:convo) { create(:conversation) }
  let!(:user_conversation) do
    convo.user_conversations.create(user: primary_user)
  end

  let(:params) do
    OpenStruct.new(
      user_ids: [primary_user.id, secondary_user.id],
      conversation_id: convo.id,
      requester_id: primary_user.id,
      date_of_complaint: '2021-06-01',
      description: 'description',
      resolution: 'resolution',
      tag: 'tag',
      status: 'status',
      cx_lead: 'Sam'
    )
  end

  let!(:resolved_complaint) do
    create(
      :cx_complaint,
      creator: admin,
      requester_id: params.requester_id,
      conversation_id: params.conversation_id,
      date_of_complaint: params.date_of_complaint,
      description: params.description,
      resolution: params.resolution,
      tag: params.tag,
      status: 'resolved',
      cx_lead: params.cx_lead
    )
  end

  let!(:unresolved_complaint) do
    create(
      :cx_complaint,
      creator: admin,
      requester_id: params.requester_id,
      conversation_id: params.conversation_id,
      date_of_complaint: params.date_of_complaint,
      description: params.description,
      resolution: params.resolution,
      tag: params.tag,
      status: 'pending',
      cx_lead: params.cx_lead
    )
  end

  context 'without an authenticated admin' do
    let(:ctx) { { current_admin: nil } }

    it 'returns nil' do
      expect(resolve).to eq nil
    end
  end

  context 'with an authenticated admin' do
    it 'returns complaint filter counts' do
      expect(resolve).to eq(
        [
          { title: 'all', count: CxComplaint.count },
          { title: 'resolved', count: 1 },
          { title: 'unresolved', count: 1 }
        ]
      )
    end
  end
end
