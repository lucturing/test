require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::SubmitAccountApplication do
  let(:user) { create(:user) }
  let(:partner) { create(:user) }
  let!(:relationship) do
    Relationship.create_couple(user: user, partner: partner)
  end
  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  describe '#resolve' do
    context 'without an authenticated user' do
      let(:ctx) { {} }

      it 'returns an error response' do
        expect(subject.resolve).to eq OpenStruct.new(
             account_application: nil,
             errors: [
               { path: %w[attributes user], message: 'must be signed in' }
             ],
             onboarding_status: nil
           )
      end
    end

    context 'with an authenticated user' do
      context 'that has a TP id' do
        it 'returns the expected response if the user has no app' do
          user.update(onboarding_status: 'pending_partner', tp_id: '1234')
          expect(subject.resolve).to eq OpenStruct.new(
               account_application: nil,
               errors: [],
               onboarding_status: 'pending_partner'
             )
        end

        it 'returns the expected response if the user already has a pending account app' do
          app = create(:account_application, user_ids: [user.id])
          user.update(onboarding_status: 'pending_partner', tp_id: '1234')
          expect(subject.resolve).to eq OpenStruct.new(
               account_application: app,
               errors: [],
               onboarding_status: 'pending_partner'
             )
        end
      end

      context 'that has no TP id' do
        it 'processes a person app for them' do
          pa = Treasury::PersonApplication.new
          expect(pa).to receive(:create_from_user).with(
            user: user
          ).and_return true
          expect(Treasury::PersonApplication).to receive(:new).and_return pa
          subject.resolve
        end

        it 'returns an error response if the person application wasnt successful in getting a TP id' do
          expect_any_instance_of(Treasury::PersonApplication).to receive(
            :create_from_user
          ).and_return true
          expect(subject.resolve).to eq OpenStruct.new(
               account_application: nil,
               errors: [{ path: [], message: 'unable to submit application' }],
               onboarding_status: 'error'
             )
        end

        it 'returns the error response if person app submittal raises an error' do
          expect_any_instance_of(Treasury::PersonApplication).to receive(
            :create_from_user
          ).and_raise Treasury::Errors::PersonApplicationError.new(
                                                 'TIN must be valid'
                                               )
          expect(subject.resolve).to eq OpenStruct.new(
               account_application: nil,
               errors: [{ path: [], message: 'TIN must be valid' }],
               onboarding_status: 'error'
             )
        end
      end

      context 'that has a tp id but no partner' do
        before do
          user.update(tp_id: '12345')
          relationship.destroy
          partner.destroy
        end

        it 'delivers any unclaimed invitations' do
          inv = create(:invitation, sender_id: user.id)
          expect(inv).to receive(:handle_delivery)
          expect(user).to receive_message_chain(
            :invitations,
            :unclaimed
          ).and_return [inv]
          subject.resolve
        end

        it 'updates the user onboarding status and completion timestamp' do
          expect(user.onboarding_status).to eq nil
          expect(user.completed_onboarding_at).to eq nil
          subject.resolve
          expect(user.reload.onboarding_status).to eq 'pending_partner'
          expect(user.completed_onboarding_at).to_not eq nil
        end

        it 'returns the expected resopnse' do
          expect(subject.resolve).to eq OpenStruct.new(
               account_application: nil,
               errors: [],
               onboarding_status: 'pending_partner'
             )
        end
      end

      context 'that has a tp id and a partner without a tp id' do
        before do
          user.update(tp_id: '12345', onboarding_status: 'pending_partner')
        end

        it 'returns the expected response' do
          expect(subject.resolve).to eq OpenStruct.new(
               account_application: nil,
               errors: [],
               onboarding_status: 'pending_partner'
             )
        end
      end

      context 'that has a tp id and a partner with a tp id' do
        before do
          user.update(tp_id: '1234')
          partner.update(tp_id: '12345')
        end

        it 'creates an account application' do
          apply = Treasury::Apply.new(user: user, partner: partner)
          allow(apply.client).to receive(:post).and_return Treasury::Response
                                      .new(
                                      OpenStruct.new(
                                        {
                                          status: 200,
                                          body: {
                                            id: 'abc123',
                                            status: 'awaiting_approval'
                                          }.to_json
                                        }
                                      )
                                    )
          expect(apply).to receive(:submit).and_call_original
          expect(Treasury::Apply).to receive(:new).with(
            user: user, partner: partner
          ).and_return apply
          expect { subject.resolve }.to change(AccountApplication, :count).by(1)
        end

        context 'with an allowed application' do
          before do
            allow_any_instance_of(Treasury::Apply).to receive_message_chain(
              :client,
              :post
            ).and_return Treasury::Response.new(
                                                              OpenStruct.new(
                                                                {
                                                                  status: 200,
                                                                  body: {
                                                                    id:
                                                                      'abc123',
                                                                    status:
                                                                      'awaiting_approval'
                                                                  }.to_json
                                                                }
                                                              )
                                                            )
          end

          it 'updates the user and partner onboarding status info' do
            expect(user.completed_onboarding_at).to eq nil
            expect(partner.completed_onboarding_at).to eq nil
            expect(user.onboarding_status).to eq nil
            expect(partner.onboarding_status).to eq nil
            subject.resolve
            expect(user.reload.completed_onboarding_at).to_not eq nil
            expect(partner.reload.completed_onboarding_at).to_not eq nil
            expect(user.onboarding_status).to eq 'completed'
            expect(partner.onboarding_status).to eq 'completed'
          end

          it 'returns the expected response' do
            response = subject.resolve
            expect(response.account_application).to_not eq nil
            expect(response.errors).to eq []
            expect(response.onboarding_status).to eq 'completed'
          end
        end

        context 'with an unpersisted account application' do
          before do
            allow_any_instance_of(Treasury::Apply).to receive(
              :submit
            ).and_return AccountApplication.new(response: 'invalid TIN')
          end

          it 'updates the user and partner onboarding status info' do
            expect(user.completed_onboarding_at).to eq nil
            expect(partner.completed_onboarding_at).to eq nil
            expect(user.onboarding_status).to eq nil
            expect(partner.onboarding_status).to eq nil
            subject.resolve
            expect(user.reload.completed_onboarding_at).to_not eq nil
            expect(partner.reload.completed_onboarding_at).to_not eq nil
            expect(user.onboarding_status).to eq 'error'
            expect(partner.onboarding_status).to eq 'error'
          end

          it 'returns the expected response' do
            expect(subject.resolve).to eq OpenStruct.new(
                 account_application: nil,
                 onboarding_status: 'error',
                 errors: [
                   { path: %w[attributes response], message: 'invalid TIN' }
                 ]
               )
          end
        end
      end
    end
  end

  describe 'integration' do
    before do
      user.update(tp_id: '12345')
      partner.update(tp_id: '54321')

      allow_any_instance_of(Treasury::Apply).to receive_message_chain(
        :client,
        :post
      ).and_return Treasury::Response.new(
                                                        OpenStruct.new(
                                                          {
                                                            status: 200,
                                                            body: {
                                                              id: 'abc123',
                                                              status:
                                                                'awaiting_approval'
                                                            }.to_json
                                                          }
                                                        )
                                                      )
    end

    let(:mutation_string) do
      <<-GRAPHQL
      mutation submitAccountApplication($input: SubmitAccountApplicationInput!) {
        submitAccountApplication(input: $input) {
          accountApplication {
            id
            status
          }
          onboardingStatus
          errors {
            path
            message
          }
        }
      }
      GRAPHQL
    end

    let(:response) do
      mutation(mutation_string, variables: { input: {} }, context: ctx)
    end

    it 'should return the expected response' do
      expect(
        response.data.dig(
          'submitAccountApplication',
          'accountApplication',
          'id'
        )
      ).to be_present
      expect(
        response.data.dig('submitAccountApplication', 'onboardingStatus')
      ).to eq 'completed'
      expect(response.data.dig('submitAccountApplication', 'errors')).to eq []
    end
  end
end
