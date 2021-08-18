require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::Admin::CreateCxComplaint do
  let(:admin) { create(:admin) }
  let(:account) { create(:account) }
  let!(:primary_user) { account.users.first }
  let(:secondary_user) { account.users.last }

  let!(:convo) { create(:conversation) }
  let!(:user_conversation) do
    convo.user_conversations.create(user: primary_user)
  end

  let(:context) { { current_admin: admin } }
  let(:subject) do
    described_class.new(object: nil, context: context, field: nil)
  end

  let(:params) do
    OpenStruct.new(
      user_ids: [primary_user.id, secondary_user.id],
      creator_id: admin.id,
      creator_type: 'Admin',
      conversation_id: user_conversation.id,
      date_of_complaint: '2021-06-01',
      description: 'description',
      resolution: 'resolution',
      tag: 'tag',
      sub_tag: 'sub_tag',
      status: 'status',
      cx_lead: 'Sam'
    )
  end

  let(:resolve) do
    subject.resolve(
      user_ids: params.user_ids,
      creator_id: params.creator_id,
      creator_type: params.creator_type,
      conversation_id: params.conversation_id,
      date_of_complaint: params.date_of_complaint,
      description: params.description,
      resolution: params.resolution,
      tag: params.tag,
      sub_tag: params.sub_tag,
      status: params.status,
      cx_lead: params.cx_lead
    )
  end

  let(:complaint) do
    build(
      :cx_complaint,
      creator_id: params.admin_id,
      creator_type: params.creator_type,
      conversation_id: params.conversation_id,
      creator_id: params.creator_id,
      creator_type: params.creator_type,
      conversation_id: params.conversation_id,
      date_of_complaint: params.date_of_complaint,
      description: params.description,
      resolution: params.resolution,
      tag: params.tag,
      sub_tag: params.sub_tag,
      status: params.status,
      cx_lead: params.cx_lead
    )
  end

  describe '#resolve' do
    it 'requires arguments' do
      expect { subject.resolve }.to raise_error ArgumentError
      expect { resolve }.to_not raise_error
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

    context 'with an authenticated admin' do
      it 'returns the newnly created cx complaint' do
        expect(resolve.cx_complaint).to have_attributes(
          creator_id: complaint.creator_id,
          conversation_id: complaint.conversation_id,
          creator_id: complaint.creator_id,
          creator_type: complaint.creator_type,
          conversation_id: complaint.conversation_id,
          date_of_complaint: complaint.date_of_complaint,
          description: complaint.description,
          resolution: complaint.resolution,
          tag: complaint.tag,
          sub_tag: complaint.sub_tag,
          status: complaint.status,
          cx_lead: complaint.cx_lead
        )
      end

      context 'with invalid arguments it returns the error' do
        it 'users could not be found' do
          expect(
            subject.resolve(
              user_ids: [nil, secondary_user.id],
              creator_id: params.creator_id,
              creator_type: params.creator_type,
              conversation_id: params.conversation_id,
              date_of_complaint: params.date_of_complaint,
              description: params.description,
              resolution: params.resolution,
              tag: params.tag,
              sub_tag: params.sub_tag,
              status: params.status,
              cx_lead: params.cx_lead
            )
          ).to eq OpenStruct.new(
               cx_complaint: nil,
               errors: [
                 path: %w[attributes users],
                 message: 'could not be found'
               ]
             )
        end

        it 'conversation could not be found' do
          expect(
            subject.resolve(
              user_ids: params.user_ids,
              creator_id: params.creator_id,
              creator_type: params.creator_type,
              conversation_id: 983_928,
              date_of_complaint: params.date_of_complaint,
              description: params.description,
              resolution: params.resolution,
              tag: params.tag,
              sub_tag: params.sub_tag,
              status: params.status,
              cx_lead: params.cx_lead
            )
          ).to eq OpenStruct.new(
               cx_complaint: nil,
               errors: [
                 path: %w[attributes conversation],
                 message: 'could not be found'
               ]
             )
        end
      end
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
        mutation adminCreateCxComplaint($input: CreateCxComplaintInput!) {
          adminCreateCxComplaint(input: $input) {
            cxComplaint {
              id
              conversationId
              creatorId
              dateOfComplaint
              description
              resolution
              status
            }
            errors {
              path
              message
            }
          }
        }
      GRAPHQL

    context 'adminCreateCxComplaint type' do
      let(:response) do
        mutation(
          query_string,
          variables: {
            input: {
              user_ids: params.user_ids,
              creator_id: params.creator_id,
              creator_type: params.creator_type,
              conversation_id: params.conversation_id,
              date_of_complaint: params.date_of_complaint,
              description: params.description,
              resolution: params.resolution,
              tag: params.tag,
              sub_tag: params.sub_tag,
              status: params.status
            }
          },
          context: {
            current_admin: admin
          }
        )
      end

      it 'should return the expected response' do
        new_complaint_obj = response.data['adminCreateCxComplaint']
        expect(new_complaint_obj['errors']).to eq []
        cx_complaint = new_complaint_obj['cxComplaint']
        expect(cx_complaint['conversationId']).to eq complaint.conversation_id
             .to_s
        expect(cx_complaint['dateOfComplaint'].to_date).to eq complaint
             .date_of_complaint
        expect(cx_complaint['resolution']).to eq complaint.resolution
        expect(cx_complaint['description']).to eq complaint.description
        expect(cx_complaint['status']).to eq complaint.status
      end
    end
  end
end
