require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::Admin::EditConversation do
  let!(:admin) { create(:admin) }
  let!(:convo) { create(:conversation) }
  let(:ctx) { { current_admin: admin } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  let(:args) { { id: convo.id, assigned_admin_id: admin.id } }

  context 'admin is not signed in' do
    let(:ctx) { { current_admin: nil } }

    it 'returns an empty response' do
      expect(subject.resolve(**args)).to eq OpenStruct.new(
           conversation: nil,
           errors: [
             { path: %w[attributes admin], message: 'must be signed in' }
           ]
         )
    end
  end

  context 'with valid arguments' do
    it 'sets the assigned admin id if provided' do
      expect(convo.assigned_admin_id).to eq nil
      subject.resolve(**args)
      expect(convo.reload.assigned_admin_id).to eq admin.id
    end

    it 'updates the subject' do
      expect(convo.subject).to_not eq 'hahaha'
      subject.resolve(id: convo.id, subject: 'hahaha')
      expect(convo.reload.subject).to eq 'hahaha'
    end

    it 'does not clear the assigned admin if not provided' do
      convo.update(assigned_admin_id: admin.id)
      subject.resolve(id: convo.id, assigned_admin_id: nil)
      expect(convo.reload.assigned_admin_id).to eq admin.id
    end

    it 'sets resolved if resolved' do
      expect(convo.resolved_at).to eq nil
      subject.resolve(id: convo.id, resolved: true)
      expect(convo.reload.resolved_at).to_not eq nil
      expect(convo.resolved_by_id).to eq admin.id
    end

    it 'sets product_raised if product_raised' do
      expect(convo.product_raised).to eq false
      subject.resolve(id: convo.id, product_raised: true)
      expect(convo.reload.product_raised).to eq true
    end

    it 'updates resolve values if already resolved' do
      t = Time.current.beginning_of_minute
      convo.update(resolved_at: t, resolved_by_id: 1234)
      subject.resolve(id: convo.id, resolved: false)
      expect(convo.reload.resolved_at).to eq nil
      expect(convo.resolved_by_id).to eq nil
    end

    it 'doesnt change resolve values if already resolved and resolved is nil' do
      t = Time.current.beginning_of_minute
      convo.update(resolved_at: t, resolved_by_id: 1234)
      subject.resolve(id: convo.id, resolved: nil)
      expect(convo.reload.resolved_at).to eq t
      expect(convo.resolved_by_id).to eq 1234
    end

    it 'returns an error response if the admin cant be found' do
      expect(
        subject.resolve(id: convo.id, assigned_admin_id: 1234)
      ).to eq OpenStruct.new(
           conversation: nil,
           errors: [
             {
               path: %w[attributes assignedAdminId],
               message: 'could not be found'
             }
           ]
         )
    end

    it 'returns an error response if the convo cant be found' do
      expect(subject.resolve(id: 1234)).to eq OpenStruct.new(
           conversation: nil,
           errors: [{ path: %w[attributes id], message: 'could not be found' }]
         )
    end

    it 'returns the expected response when successful' do
      expect(subject.resolve(id: convo.id)).to eq OpenStruct.new(
           conversation: convo,
           errors: []
         )
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
        mutation adminEditConversation($input: EditConversationInput!) {
          adminEditConversation(input: $input) {
            conversation {
              id
              assignedAdminId
            }
            errors {
              path
              message
            }
          }
        }
      GRAPHQL

    context 'conversation type' do
      let(:response) do
        mutation(
          query_string,
          variables: {
            input: {
              id: convo.id,
              assigned_admin_id: admin.id
            }
          },
          context: {
            current_admin: admin
          }
        )
      end

      it 'should return the expected response' do
        expect(response.data['adminEditConversation']['errors']).to eq []
        expect(
          response.data['adminEditConversation']['conversation']['id']
        ).to eq convo.id.to_s
        expect(
          response.data['adminEditConversation']['conversation'][
            'assignedAdminId'
          ]
        ).to eq admin.id.to_s
      end
    end
  end
end
