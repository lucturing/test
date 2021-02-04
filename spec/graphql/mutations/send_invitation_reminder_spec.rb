require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::SendInvitationReminder do
  let(:tmp_user) { build(:user) }
  let(:user) do
    create(
      :user,
      pending_partner_first_name: tmp_user.first_name,
      pending_partner_last_name: tmp_user.last_name,
      pending_relationship_status: 'married'
    )
  end
  let!(:invitation) do
    create(
      :invitation,
      sender: user,
      email: tmp_user.email,
      phone_number: tmp_user.phone_number,
      claimed_at: nil
    )
  end

  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  let(:resolve) { subject.resolve }

  describe '#resolve' do
    it 'returns an error response if user isnt signed in' do
      expect(
        described_class.new(object: nil, context: {}, field: nil).resolve
      ).to eq OpenStruct.new(
           ok: false,
           errors: [
             { path: %w[attributes user], message: 'must be logged in' }
           ],
           invitation: nil
         )
    end

    it 'returns an error response if current user doesnt have unclaimed invitations' do
      invitation.update(claimed_at: Time.now.utc)
      expect(subject.resolve).to eq OpenStruct.new(
           ok: false,
           errors: [
             { path: %w[attributes invitation], message: 'could not be found' }
           ],
           invitation: nil
         )
    end

    it 'returns success and enqueues the invitation delivery' do
      expect(Mailers::InvitationMailerJob).to receive(:perform_later).with(
        id: invitation.id
      )
      expect(subject.resolve).to eq OpenStruct.new(
           ok: true, errors: [], invitation: invitation
         )
    end

    it 'delivers the invitation now if specified' do
      expect(Mailers::InvitationMailerJob).to receive_message_chain(
        :new,
        :perform
      ).with(id: invitation.id)
      expect(subject.resolve(send_now: true)).to eq OpenStruct.new(
           ok: true, errors: [], invitation: invitation
         )
    end
  end

  describe 'integration' do
    let(:mutation_string) do
      <<-GRAPHQL
      mutation sendInvitationReminder($input: SendInvitationReminderInput!) {
        sendInvitationReminder(input: $input) {
          ok
          errors {
            path
            message
          }
          invitation {
            id
          }
        }
      }
      GRAPHQL
    end

    let(:response) do
      mutation(mutation_string, variables: { input: {} }, context: ctx)
    end

    it 'should return the expected response' do
      d = response.data.dig('sendInvitationReminder')
      expect(d['ok']).to eq true
      expect(d['errors']).to eq []
      expect(d['invitation']['id']).to eq invitation.id.to_s
    end
  end
end
