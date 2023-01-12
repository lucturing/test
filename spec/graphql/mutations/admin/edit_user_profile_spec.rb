require 'rails_helper'

describe Mutations::Admin::EditUserProfile do
  let!(:admin) { create(:admin) }
  let!(:user) { create(:user) }

  let(:ctx) { { current_admin: admin } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  describe '#resolve' do
    before do
      allow_any_instance_of(Address::Domestic).to receive(:valid?) { true }
    end
    context 'without an authenticated admin' do
      let(:ctx) { {} }

      it 'returns an error response' do
        expect(subject.resolve).to eq OpenStruct.new(
             user: nil,
             errors: [
               { path: %w[attributes admin], message: 'must be signed in' }
             ]
           )
      end
    end

    context 'with an authenticated admin' do
      context 'updating the pfm_user' do
        let!(:a_different_pfm_user) do
          create(
            :pfm_user,
            phone_number: '3459876542',
            email: 'notmyemail@aol.com'
          )
        end

        it 'wont update pfm_user attributes without a note' do
          user.pfm_user.update(first_name: 'bob')
          subject.resolve(id: user.id, first_name: 'john')
          expect(user.pfm_user.reload.first_name).to eq 'bob'
        end

        it 'updates pfm_user attributes with a note' do
          subject.resolve(id: user.id, note: 'im a note', first_name: 'john')
          expect(user.pfm_user.reload.first_name).to eq 'john'
        end

        it 'wont update if values are empty strings' do
          user.pfm_user.update(first_name: 'bob')
          subject.resolve(id: user.id, note: 'im a note', first_name: '')
          expect(user.pfm_user.reload.first_name).to eq 'bob'
        end

        it 'wont update nil values' do
          user.pfm_user.update(first_name: 'bob')
          subject.resolve(id: user.id, note: 'im a note', first_name: nil)
          expect(user.pfm_user.reload.first_name).to eq 'bob'
        end

        it 'wont update and returns an error if a phone number is already in use' do
          expect(
            subject.resolve(
              id: user.id,
              note: 'im a note',
              phone_number: '3459876542'
            )
          ).to eq OpenStruct.new(
               user: nil,
               errors: [
                 path: %w[attributes phoneNumber],
                 message: 'That phone number is already in use.'
               ]
             )
          expect(user.pfm_user.reload.phone_number).to_not eq '3459876542'
        end

        it 'wont update and returns an error if an email is already in use' do
          expect(
            subject.resolve(
              id: user.id,
              note: 'im a note',
              email: 'notmyemail@aol.com'
            )
          ).to eq OpenStruct.new(
               user: nil,
               errors: [
                 path: %w[attributes email],
                 message: 'That email address is already in use.'
               ]
             )
          expect(user.pfm_user.reload.email).to_not eq 'notmyemail@aol.com'
        end

        context 'updating pfm_user and profile' do
          it 'updates the corresponding fields' do
            subject.resolve(
              id: user.id,
              note: 'im a note',
              first_name: 'vinny',
              legal_first_name: 'vincent'
            )
            expect(user.pfm_user.reload.first_name).to eq 'vinny'
            expect(user.profile.reload.legal_first_name).to eq 'vincent'
          end
        end
      end

      context 'when address is changed' do
        it 'enqueues a TP address update job' do
          expect(Users::UpdateTpAddressJob).to receive(:perform_later).with(
            user_id: user.id
          )
          subject.resolve(
            id: user.id,
            street_address_1: '123 Cheese St.',
            city: 'Brie',
            state: 'WI',
            zipcode: '54321'
          )
        end
      end

      context 'when only DOB is changed' do
        it 'does not enqueue a TP address update job' do
          expect(Users::UpdateTpAddressJob).to_not receive(:perform_later)
          subject.resolve(id: user.id, date_of_birth: Date.current.to_s)
        end
      end

      it 'updates expected attribute on the user profile',
         :aggregate_failures do
        args = {
          street_address_1: '123 My Rd',
          street_address_2: 'Apt 2',
          city: 'San Francisco',
          state: 'CA',
          zipcode: '94350',
          date_of_birth: 19.years.ago.to_date.to_s,
          mailing_street_address_1: '456 My Rd',
          mailing_street_address_2: 'Box 213',
          mailing_city: 'San Bernadino',
          mailing_state: 'CA',
          mailing_zipcode: '94351'
        }
        args.map { |k, v| expect(user.profile.send(k)).to_not eq v }

        expect(subject.resolve(**args.merge(id: user.id))).to eq OpenStruct.new(
             user: user,
             errors: []
           )

        user.profile.reload
        args.map do |k, v|
          if k == :date_of_birth
            expect(user.profile.send(k).to_s).to eq v
          else
            expect(user.profile.send(k)).to eq v
          end
        end
      end

      it 'wont update the profile with blank values' do
        args = {
          street_address_1: '',
          street_address_2: '',
          city: '',
          state: '',
          zipcode: '',
          date_of_birth: '',
          mailing_street_address_1: '',
          mailing_street_address_2: '',
          mailing_city: '',
          mailing_state: '',
          mailing_zipcode: ''
        }

        args.map { |k, v| expect(user.profile.send(k)).to_not eq v }
        expect(subject.resolve(**args.merge(id: user.id))).to eq OpenStruct.new(
             user: user,
             errors: []
           )
        user.profile.reload
        args.map do |k, v|
          unless k.in?(%i[street_address_2 mailing_street_address_2])
            expect(user.profile.send(k)).to_not eq v
          end
        end
      end

      it 'wont update the profile with null values' do
        user.profile.update(
          street_address_1: '123 My Rd',
          street_address_2: 'Apt 2',
          city: 'San Francisco',
          state: 'CA',
          zipcode: '94350',
          date_of_birth: Date.current.to_s,
          mailing_street_address_1: '456 My Rd',
          mailing_street_address_2: 'Box 213',
          mailing_city: 'San Bernadino',
          mailing_state: 'CA',
          mailing_zipcode: '94351'
        )

        args = {
          street_address_1: nil,
          street_address_2: nil,
          city: nil,
          state: nil,
          zipcode: nil,
          date_of_birth: nil,
          mailing_street_address_1: nil,
          mailing_street_address_2: nil,
          mailing_city: nil,
          mailing_state: nil,
          mailing_zipcode: nil
        }

        args.map { |k, v| expect(user.profile.send(k)).to_not eq v }
        expect(subject.resolve(**args.merge(id: user.id))).to eq OpenStruct.new(
             user: user,
             errors: []
           )
        user.profile.reload
        args.map { |k, v| expect(user.profile.send(k)).to_not eq v }
      end
    end
  end
end
