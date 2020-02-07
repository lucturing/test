require 'rails_helper'

describe Mutations::EditUser do
  let(:user) { create(:user) }
  let(:ctx) { { current_user: user } }
  let(:subject) do
    described_class.new(
      object: nil,
      context: ctx,
      field: nil
    )
  end

  describe '#resolve' do
    context 'without an authenticated user' do
      let(:ctx) { { } }

      it 'returns an error response' do
        expect(subject.resolve(args: {})).to eq OpenStruct.new(
          user: nil,
          errors: [{
            path: ['attributes', 'user'],
            message: 'must be signed in'
          }]
        )
      end
    end

    context 'with an authenticated user' do
      let(:pfm_user) { user.pfm_user }

      it 'updates the pfm_user with expected attributes' do
        args = {
          email: 'test@test.com',
          first_name: 'Zeta',
          last_name: 'User',
          phone_number: '1234567890'
        }

        args.map do |k,v|
          expect(pfm_user.send(k)).to_not eq v
        end
        expect(subject.resolve(args)).to eq OpenStruct.new(user: user, errors: [])
        pfm_user.reload
        args.map do |k,v|
          expect(pfm_user.send(k)).to eq v
        end
      end

      it 'wont update the pfm_user with blank values' do
        args = {
          email: '',
          first_name: '',
          last_name: '',
          phone_number: ''
        }

        args.map do |k,v|
          expect(pfm_user.send(k)).to_not eq v
        end
        expect(subject.resolve(args)).to eq OpenStruct.new(user: user, errors: [])
        pfm_user.reload
        args.map do |k,v|
          expect(pfm_user.send(k)).to_not eq v
        end
      end

      it 'wont update the pfm_user with null values' do
        args = {
          email: nil,
          first_name: nil,
          last_name: nil,
          phone_number: nil
        }

        args.map do |k,v|
          expect(pfm_user.send(k)).to_not eq v
        end
        expect(subject.resolve(args)).to eq OpenStruct.new(user: user, errors: [])
        pfm_user.reload
        args.map do |k,v|
          expect(pfm_user.send(k)).to_not eq v
        end
      end

      it 'updates expected attribute on the user profile' do
        args = {
          street_address_1: '123 My Rd',
          street_address_2: 'Apt 2',
          city: 'San Francisco',
          state: 'CA',
          zipcode: '94350',
          date_of_birth: Date.today.to_s,
          occupation: 'dev',
          source_of_income: 'paycheck',
          individual_annual_income: '10,000',
          pay_frequency: 'bi-weekly',
          ssn: '111-11-1111'
        }
        args.map do |k,v|
          expect(user.profile.send(k)).to_not eq v
        end
        expect(subject.resolve(args)).to eq OpenStruct.new(user: user, errors: [])
        user.profile.reload
        args.map do |k,v|
          if k == :date_of_birth
            expect(user.profile.send(k).to_s).to eq v
          elsif k == :ssn
            expect(user.profile.decrypted_ssn(decrypter: user)).to eq v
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
          occupation: '',
          source_of_income: '',
          individual_annual_income: '',
          pay_frequency: '',
          ssn: ''
        }

        args.map do |k,v|
          expect(user.profile.send(k)).to_not eq v
        end
        expect(subject.resolve(args)).to eq OpenStruct.new(user: user, errors: [])
        user.profile.reload
        args.map do |k,v|
          unless k == :street_address_2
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
          date_of_birth: Date.today.to_s,
          occupation: 'dev',
          source_of_income: 'paycheck',
          individual_annual_income: '10,000',
          pay_frequency: 'bi-weekly',
          ssn: '111-11-1111'
        )

        args = {
          street_address_1: nil,
          street_address_2: nil,
          city: nil,
          state: nil,
          zipcode: nil,
          date_of_birth: nil,
          occupation: nil,
          source_of_income: nil,
          individual_annual_income: nil,
          pay_frequency: nil,
          ssn: nil
        }

        args.map do |k,v|
          expect(user.profile.send(k)).to_not eq v
        end
        expect(subject.resolve(args)).to eq OpenStruct.new(user: user, errors: [])
        user.profile.reload
        args.map do |k,v|
          expect(user.profile.send(k)).to_not eq v
        end
      end
    end
  end
end