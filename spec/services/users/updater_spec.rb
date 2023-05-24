require 'rails_helper'

RSpec.describe Users::Updater do
  let_it_be(:user) { create :user, :with_partner, :with_account }

  subject { described_class.new(user: user, **params) }

  describe '#process' do
    context 'parameters are valid' do
      let(:params) do
        {
          seen_ftes: ['applesauce'],
          relationship_status: 'dating',
          timezone: 'America/New_York',
          pending_partner_first_name: 'Frank',
          pending_partner_last_name: 'Enbeans',
          pending_partner_date_of_birth: '12/12/1912'
        }
      end

      it 'updates user fields' do
        expect { subject.process }.to(
          change do
              user.reload.values_at(params.except(:relationship_status).keys)
            end
            .from([[], nil, nil, nil, nil])
            .to(
              [
                ['applesauce'],
                'America/New_York',
                'Frank',
                'Enbeans',
                Date.parse('12/12/1912')
              ]
            )
        )
      end

      it 'updates the relationship status' do
        expect { subject.process }.to(
          change { user.relationships.last.reload.status }.to('dating')
        )
      end
    end

    context 'with an invalid timezone' do
      let(:params) { { timezone: 'Venus' } }

      it 'does not update the users timezone' do
        expect { subject.process }.to_not change { user.reload.timezone }
      end
    end

    context 'with legacy goalsSort preferences' do
      let(:goala) { create :goal, account: user.accounts.first }
      let(:goalb) { create :goal, account: user.accounts.first }

      let(:params) do
        {
          preferences: {
            'goalsSort' => {
              user.accounts.first.id.to_s => [goalb.id, goala.id]
            }
          }.to_json
        }
      end

      it 'updates the goalsSort preferences' do
        expect(user.preferences['goalsSort']).to eq nil
        subject.process
        expect(user.reload.preferences['goalsSort']).to eq(
          { user.accounts.first.id.to_s => [goalb.id, goala.id] }
        )
      end

      it 'updates the subaccount user preferences position' do
        expect(
          goala.subaccount_user_preferences.find_by(user: user).position
        ).to eq -1
        expect(
          goalb.subaccount_user_preferences.find_by(user: user).position
        ).to eq -1
        subject.process
        expect(
          goala.subaccount_user_preferences.find_by(user: user).position
        ).to eq 1
        expect(
          goalb.subaccount_user_preferences.find_by(user: user).position
        ).to eq 0
      end
    end
  end

  describe '#valid_params?' do
    context 'parameters are valid' do
      let(:params) do
        {
          seen_ftes: ['applesauce'],
          relationship_status: 'dating',
          timezone: 'America/New_York',
          pending_partner_first_name: 'Frank',
          pending_partner_last_name: 'Enbeans',
          pending_partner_date_of_birth: '12/12/1912'
        }
      end

      it 'is true' do
        expect(subject.valid_params?).to be true
      end

      context 'with an invalid partner name field' do
        let(:params) do
          {
            pending_partner_first_name: 'Frank123',
            pending_partner_last_name:
              'Enbeans 0v0 Wooo-eeeeeeeWOWOWOWOWOWOWOWOOW'
          }
        end

        it 'is false' do
          expect(subject.valid_params?).to be false
        end

        it 'has appropriate error messages' do
          subject.valid_params?
          expect(subject.errors).to eq [
               {
                 pending_partner_first_name:
                   "Sorry, your partner's first name can only contain letters, apostrophes or dashes."
               },
               {
                 pending_partner_last_name:
                   "Sorry, your partner's last name can only contain letters, apostrophes or dashes and cannot be longer than 35 characters."
               }
             ]
        end
      end

      context 'with an invalid partner DOB' do
        let(:params) { { pending_partner_date_of_birth: '0/1600' } }

        it 'is false' do
          expect(subject.valid_params?).to be false
        end

        it 'has appropriate error messages' do
          subject.valid_params?
          expect(subject.errors).to eq(
            [
              {
                pending_partner_date_of_birth:
                  "Your partner's date of birth must be a valid date."
              }
            ]
          )
        end
      end

      context 'with a too-old partner DOB' do
        let(:params) { { pending_partner_date_of_birth: '1/12/1600' } }

        it 'is false' do
          expect(subject.valid_params?).to be false
        end

        it 'has appropriate error messages' do
          subject.valid_params?
          expect(subject.errors).to eq(
            [
              {
                pending_partner_date_of_birth:
                  'Did you know? The oldest known person on record lived 122 years.'
              }
            ]
          )
        end
      end

      context 'with a too-young partner DOB' do
        let(:params) { { pending_partner_date_of_birth: 17.years.ago.iso8601 } }

        it 'is false' do
          expect(subject.valid_params?).to be false
        end

        it 'has appropriate error messages' do
          subject.valid_params?
          expect(subject.errors).to eq(
            [
              {
                pending_partner_date_of_birth:
                  'Your partner needs to be 18 years or older to open an account.'
              }
            ]
          )
        end
      end
    end
  end
end
