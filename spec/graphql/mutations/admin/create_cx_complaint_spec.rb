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
      conversation_id: convo.id,
      requester_id: primary_user.id,
      date_of_complaint: '2021-06-01',
      description: 'description',
      resolution: 'resolution',
      tag: 'tag',
      sub_tag: 'sub_tag',
      status: 'status',
      cx_lead: 'Sam',
      raised_to_compliance: false,
      reported_to_regulatory_authority: false,
      escalate_to_piermont: false,
      date_of_resolution: '2021-06-01',
      received_by: 'Godzilla'
    )
  end

  let(:resolve) { subject.resolve(**params.to_h) }

  let(:complaint) do
    build(
      :cx_complaint,
      creator: admin,
      requester_id: params.requester_id,
      conversation_id: params.conversation_id,
      date_of_complaint: params.date_of_complaint,
      description: params.description,
      resolution: params.resolution,
      tag: params.tag,
      sub_tag: params.sub_tag,
      status: params.status,
      cx_lead: params.cx_lead,
      raised_to_compliance: params.raised_to_compliance,
      reported_to_regulatory_authority: params.reported_to_regulatory_authority,
      escalate_to_piermont: params.escalate_to_piermont,
      date_of_resolution: params.date_of_resolution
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
      it 'returns the newly created cx complaint' do
        expect(resolve.cx_complaint).to have_attributes(
          date_of_complaint: complaint.date_of_complaint,
          description: complaint.description,
          resolution: complaint.resolution,
          tag: complaint.tag,
          sub_tag: complaint.sub_tag,
          status: complaint.status,
          cx_lead: complaint.cx_lead
        )
      end

      context 'with related transactions' do
        let(:disputed) { create_list(:tran, 3) }
        let(:related) { create_list(:tran, 2) }
        let(:params) do
          OpenStruct.new(
            user_ids: [primary_user.id, secondary_user.id],
            conversation_id: convo.id,
            requester_id: primary_user.id,
            date_of_complaint: '2021-06-01',
            description: 'description',
            resolution: 'resolution',
            tag: 'tag',
            sub_tag: 'sub_tag',
            status: 'status',
            cx_lead: 'Sam',
            transaction_ids: disputed.pluck(:id),
            undisputed_transaction_ids: related.pluck(:id),
            raised_to_compliance: false,
            reported_to_regulatory_authority: false,
            escalate_to_piermont: false,
            date_of_resolution: '2021-06-01',
            received_by: 'Godzilla'
          )
        end

        it 'associates the transactions correctly' do
          complaint = resolve.cx_complaint

          expect(complaint).to have_attributes(
            persisted?: true,
            trans: disputed,
            undisputed_trans: related
          )
        end
      end

      context 'with invalid arguments it returns the error' do
        it 'users could not be found' do
          expect(
            subject.resolve(
              user_ids: [nil, nil],
              conversation_id: params.conversation_id,
              requester_id: params.requester_id,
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
              requester_id: params.requester_id,
              conversation_id: 0,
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
              requester_id: params.requester_id,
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
