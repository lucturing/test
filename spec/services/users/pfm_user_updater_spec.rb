require 'rails_helper'

RSpec.describe Users::PfmUserUpdater do
  let_it_be(:user) { create :user, :with_partner, :with_account }
  let(:initial_first_name) { 'Frankie' }
  let(:initial_last_name) { 'Beans' }
  let(:initial_email) { 'beans@toast.com' }
  let(:initial_phone) { '1236547890' }
  let(:pfm_user) do
    user.pfm_user.tap do |u|
      u.update(
        first_name: initial_first_name,
        last_name: initial_last_name,
        email: initial_email,
        phone_number: initial_phone
      )
    end
  end

  subject { described_class.new(user: user, **params) }

  describe '#process' do
    context 'parameters are valid' do
      let(:params) do
        {
          first_name: 'Sham',
          last_name: 'Payne',
          email: 'apples@orange.com',
          phone_number: '2223334444'
        }
      end

      it 'updates pfm user fields' do
        expect { subject.process }.to(
          change { pfm_user.reload.values_at(params.keys) }
            .from(
              [
                initial_first_name,
                initial_last_name,
                initial_email,
                initial_phone
              ]
            )
            .to(params.values)
        )
      end
    end
  end

  describe '#valid_params?' do
    context 'parameters are valid' do
      let(:params) do
        {
          first_name: 'Sham',
          last_name: 'Payne',
          email: 'apples@orange.com',
          phone_number: '2223334444'
        }
      end

      it 'is true' do
        expect(subject.valid_params?).to be true
      end
    end

    context 'with an invalid name' do
      let(:params) do
        {
          first_name: 'L33t',
          last_name: 'EEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEEE'
        }
      end

      it 'is false' do
        expect(subject.valid_params?).to be false
      end

      it 'has appropriate error messages' do
        subject.valid_params?
        expect(subject.errors).to eq [
             {
               first_name:
                 'Sorry, your first name can only contain letters, apostrophes or dashes.'
             },
             {
               last_name:
                 'Sorry, your last name cannot be longer than 35 characters.'
             }
           ]
      end
    end

    context 'with an invalid email' do
      context 'not a valid email' do
        let(:params) { { email: 'not an email' } }

        it 'is false' do
          expect(subject.valid_params?).to be false
        end

        it 'has appropriate error messages' do
          subject.valid_params?
          expect(subject.errors).to eq(
            [{ email: 'Sorry, your email must be a valid email address.' }]
          )
        end
      end

      context 'too long' do
        let(:params) do
          { email: 'this_is_a_very_long_email_address@alongdomainname.co.uk' }
        end

        it 'is false' do
          expect(subject.valid_params?).to be false
        end

        it 'has appropriate error messages' do
          subject.valid_params?
          expect(subject.errors).to eq(
            [
              {
                email: 'Sorry, your email cannot be longer than 50 characters.'
              }
            ]
          )
        end
      end

      context 'already belongs to someone else' do
        let_it_be(:other_user) do
          create :pfm_user, email: 'this.is.taken@email.com'
        end
        let(:params) { { email: 'this.is.taken@email.com' } }

        it 'is false' do
          expect(subject.valid_params?).to be false
        end

        it 'has appropriate error messages' do
          subject.valid_params?
          expect(subject.errors).to eq(
            [{ email: 'That email address is already in use.' }]
          )
        end
      end

      context 'has an unclaimed invitiation on it' do
        let_it_be(:invite) do
          create :invitation, sender: user, email: 'invited@email.co.uk'
        end

        let(:params) { { email: 'invited@email.co.uk' } }

        it 'is false' do
          expect(subject.valid_params?).to be false
        end

        it 'has appropriate error messages' do
          subject.valid_params?
          expect(subject.errors).to eq(
            [{ email: 'An invitation for that email already exists.' }]
          )
        end
      end
    end

    context 'with an invalid phone number' do
      context 'not a valid phone number' do
        let(:params) { { phone_number: '123' } }

        it 'is false' do
          expect(subject.valid_params?).to be false
        end

        it 'has appropriate error messages' do
          subject.valid_params?
          expect(subject.errors).to eq(
            [
              {
                phone_number: 'Your phone number must be ten digits in length.'
              }
            ]
          )
        end
      end

      context 'belongs to an existing user' do
        let_it_be(:other_user) { create :pfm_user, phone_number: '1112223333' }
        let(:params) { { phone_number: '1112223333' } }

        it 'is false' do
          expect(subject.valid_params?).to be false
        end

        it 'has appropriate error messages' do
          subject.valid_params?
          expect(subject.errors).to eq(
            [{ phone_number: 'That phone number is already in use.' }]
          )
        end
      end

      context 'has an unclaimed invitiation on it' do
        let_it_be(:invite) do
          create :invitation, sender: user, phone_number: '1112223333'
        end
        let(:params) { { phone_number: '1112223333' } }

        it 'is false' do
          expect(subject.valid_params?).to be false
        end

        it 'has appropriate error messages' do
          subject.valid_params?
          expect(subject.errors).to eq(
            [{ phone_number: 'That phone number has an unclaimed invitation.' }]
          )
        end
      end
    end
  end
end
