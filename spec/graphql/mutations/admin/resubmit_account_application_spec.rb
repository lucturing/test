require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::Admin::ResubmitAccountApplication do
  let(:admin) { create(:admin) }
  let!(:user) { create(:user) }
  let!(:partner) { create(:user) }
  let!(:relationship) do
    Relationship.create_couple(user: user, partner: partner)
  end

  let!(:original_app) do
    create(
      :account_application,
      bank_client: 'fbo',
      user_ids: [user.id, partner.id]
    )
  end

  let(:ctx) { { current_admin: admin } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }
  let(:resolve) { subject.resolve(id: original_app.id) }

  before do
    [user, user.partner].map do |u|
      u.profile.update(
        date_of_birth: 20.year.ago,
        ssn_token: 'abc123',
        ssn_last_4: '1234'
      )
    end
  end

  # @TODO -- gotta fix this

  describe '#resolve' do
    context 'without an authenticated admin' do
      let(:ctx) { { current_admin: nil } }

      it 'returns an error response' do
        expect(resolve).to eq OpenStruct.new(
             account_application: nil,
             errors: [path: %w[attributes admin], message: 'must be signed in']
           )
      end
    end

    # context 'with an authenticated admin' do
    #   it 'requires arguments' do
    #     expect { subject.resolve }.to raise_error ArgumentError
    #     expect { resolve }.to_not raise_error
    #   end

    #   context 'with valid args' do
    #     it 'returns the newly resubmitted account_application' do
    #       expect(
    #         resolve.account_application.is_a?(AccountApplication)
    #       ).to eq true
    #     end

    #     it 'archives the old account application' do
    #       expect(original_app.archived_at).to eq nil

    #       new_user_app = user.person_applications.create(bank_client: 'fbo')
    #       new_partner_app =
    #         user.partner.person_applications.create(bank_client: 'fbo')
    #       expect(original_app.users.first.person_applications).to receive(
    #         :create
    #       ).with(bank_client: original_app.bank_client).and_return new_user_app
    #       expect(original_app.users.last.person_applications).to receive(
    #         :create
    #       ).with(
    #         bank_client: original_app.bank_client
    #       ).and_return new_partner_app
    #       uas =
    #         PersonApplications::Submitter.new(person_application: new_user_app)
    #       success_response =
    #         OpenStruct.new(
    #           success?: true,
    #           data: OpenStruct.new(id: 'tp_id_is_good' + SecureRandom.hex)
    #         )
    #       expect(uas.client.person_application_api).to receive(
    #         :create
    #       ).and_return success_response
    #       expect(uas).to receive(:process).and_call_original
    #       expect(PersonApplications::Submitter).to receive(:new).with(
    #         person_application: new_user_app
    #       ).and_return uas

    #       pas =
    #         PersonApplications::Submitter.new(
    #           person_application: new_partner_app
    #         )
    #       success_response =
    #         OpenStruct.new(
    #           success?: true,
    #           data: OpenStruct.new(id: 'tp_id_is_good' + SecureRandom.hex)
    #         )
    #       expect(pas.client.person_application_api).to receive(
    #         :create
    #       ).and_return success_response
    #       expect(pas).to receive(:process).and_call_original
    #       expect(PersonApplications::Submitter).to receive(:new).with(
    #         person_application: new_partner_app
    #       ).and_return pas
    #       expect(AccountApplication).to receive(:find_by).with(
    #         id: original_app.id
    #       ).and_return original_app

    #       r = resolve

    #       expect(original_app.reload.archived_at).to_not eq nil
    #     end
    #   end
    # end
  end
end
