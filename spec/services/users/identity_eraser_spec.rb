require 'rails_helper'

RSpec.describe Users::IdentityEraser do
  let!(:original_email) { 'original@email.com' }
  let!(:original_phone) { '1234567890' }
  let!(:user) do
    create :user,
           :with_partner,
           :with_account,
           email: original_email,
           phone_number: original_phone
  end
  let(:account) { user.accounts.first }
  let(:params) { { email: user.email, phone_number: user.phone_number } }
  subject { described_class.new(**params) }

  before { allow(Heimdall::User).to receive(:update) }

  describe '#process' do
    context 'when user with the provided info exists has no applications' do
      let!(:user) do
        create :user, email: 'an_email@boop.snoots', phone_number: '9178675309'
      end

      it 'returns true' do
        expect(subject.process).to be true
        expect(subject.errors).to eq []
      end

      it 'expunges the matching field(s) only' do
        expect { subject.process }.to change {
            user.reload.values_at(:email, :phone_number)
          }
          .from(%w[an_email@boop.snoots 9178675309])
          .to([a_string_matching(/archived\+.+@askzeta\.com/), '5555555555'])
      end

      context 'and invitations exist' do
        let!(:invitation) do
          create :invitation,
                 sender: create(:user),
                 email: 'some_other@email.co',
                 phone_number: '9178675309'
        end

        it 'creates the right system logs', :aggregate_failures do
          expect { subject.process }.to change { SystemLog.count }.by(2)
          expect(SystemLog.last).to have_attributes(
            context: 'admin_action',
            event: 'admin_expunge_data',
            object: invitation,
            message: 'Expunged Invitation data'
          )

          expect(SystemLog.last.data).to match(
            {
              old_phone_number: '9178675309',
              new_phone_number: '5555555555'
            }.stringify_keys
          )
          expect(SystemLog.second_to_last).to have_attributes(
            context: 'admin_action',
            event: 'admin_expunge_data',
            object: user,
            message: 'Expunged User data'
          )
          expect(SystemLog.second_to_last.data).to match(
            {
              old_email: 'an_email@boop.snoots',
              new_email: a_string_matching(/archived\+.+@askzeta\.com/),
              old_phone_number: '9178675309',
              new_phone_number: '5555555555'
            }.stringify_keys
          )
        end

        it 'expunges both the invitation & users email and phone number' do
          expect { subject.process }.to change {
              [
                user.reload.values_at(:email, :phone_number),
                invitation.reload.values_at(:email, :phone_number)
              ]
            }
            .from(
              [
                %w[an_email@boop.snoots 9178675309],
                %w[some_other@email.co 9178675309]
              ]
            )
            .to(
              [
                [a_string_matching(/archived\+.+@askzeta\.com/), '5555555555'],
                %w[some_other@email.co 5555555555]
              ]
            )
        end

        context 'when a user is specified' do
          let(:params) do
            { email: user.email, phone_number: user.phone_number, user: user }
          end

          before do
            user.profile.update(ssn_token: 'real_live_token')
            allow_any_instance_of(Profile).to receive(:release_ssn)
          end

          it 'revokes the SSN' do
            expect(user.profile).to receive(:release_ssn)
            subject.process
          end

          it 'only erases the data from the given user & invitations' do
            expect { subject.process }.to change {
                [
                  user.reload.values_at(:email, :phone_number),
                  invitation.reload.values_at(:email, :phone_number)
                ]
              }
              .from(
                [
                  %w[an_email@boop.snoots 9178675309],
                  %w[some_other@email.co 9178675309]
                ]
              )
              .to(
                [
                  [
                    a_string_matching(/archived\+.+@askzeta\.com/),
                    '5555555555'
                  ],
                  %w[some_other@email.co 5555555555]
                ]
              )
          end
        end
      end
    end

    context 'when no user or invitation with the provided info exists' do
      let(:params) { { email: 'e@mail.co.jp', phone_number: '8888888888' } }

      it 'returns true' do
        expect(subject.process).to be true
      end
    end

    context 'when user with the provided info exists & has applications' do
      it 'returns false' do
        expect(subject.process).to be false
        expect(subject.errors).to eq [
             "Could not expunge data for user ##{user.id} with an open account."
           ]
      end
    end
  end
end
