require 'rails_helper'

describe Mutations::EditPartner do
  let(:partner) { create(:user) }
  let(:user) { create(:user) }
  let!(:rel) { Relationship.create_couple(user: user, partner: partner) }
  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  describe '#resolve' do
    context 'without an authenticated user' do
      let(:ctx) { {} }

      it 'returns an error response' do
        expect(subject.resolve(args: {})).to eq OpenStruct.new(
             user: nil,
             errors: [
               { path: %w[attributes user], message: 'must be signed in' }
             ]
           )
      end
    end

    context 'with an authenticated user' do
      let(:pfm_user) { partner.pfm_user }
      let(:args) do
        {
          legal_first_name: 'David',
          date_of_birth: '1976-06-27',
          ssn_token: 'tkn_12345abcdefg',
          ssn_last_4: '1234',
          city: 'Brooklyn',
          state: 'New York',
          street_address_1: '123 Main St',
          street_address_2: 'Apt 100',
          zipcode: '10010',
          mailing_city: 'Saratoga',
          mailing_state: 'New York',
          mailing_street_address_1: '456 Lake Drive',
          mailing_zipcode: '12486',
          for_fbo_opt_in: true
        }
      end

      it 'updates the pfm_user with expected attributes' do
        args = {
          email: 'test@test.com',
          first_name: 'Zeta Multiname',
          last_name: 'User Multiname',
          phone_number: '1234567890'
        }

        args.map { |k, v| expect(pfm_user.send(k)).to_not eq v }
        expect(subject.resolve(args)).to eq OpenStruct.new(
             user: partner,
             errors: []
           )
        pfm_user.reload
        args.map { |k, v| expect(pfm_user.send(k)).to eq v }
      end

      it 'disallows very long emails' do
        expect(
          pfm_user.email
        ).to_not eq 'email1234567890123456789012345678901234567890@averylongprovidername.com.au'
        expect(
          subject.resolve(
            email:
              'email1234567890123456789012345678901234567890@averylongprovidername.com.au'
          )
        ).to eq OpenStruct.new(
             user: nil,
             errors: [
               {
                 path: %w[attributes email],
                 message: 'Email cannot be longer than 50 characters.'
               }
             ]
           )
        pfm_user.reload
        expect(
          pfm_user.email
        ).to_not eq 'email1234567890123456789012345678901234567890@averylongprovidername.com.au'
      end

      it 'allows hyphenated names' do
        args = { first_name: 'Zeta-Multiname', last_name: 'User-Multiname' }

        args.map { |k, v| expect(pfm_user.send(k)).to_not eq v }
        expect(subject.resolve(args)).to eq OpenStruct.new(
             user: partner,
             errors: []
           )
        pfm_user.reload
        args.map { |k, v| expect(pfm_user.send(k)).to eq v }
      end

      it 'disallows very long first names' do
        expect(
          pfm_user.first_name
        ).to_not eq 'Apples and Cinnamon and Welsh Rarebit'
        expect(
          subject.resolve(first_name: 'Apples and Cinnamon and Welsh Rarebit')
        ).to eq OpenStruct.new(
             user: nil,
             errors: [
               {
                 path: %w[attributes firstName],
                 message:
                   "Sorry, first name cannot be longer than #{::Profile::MAX_NAME_LENGTH} characters."
               }
             ]
           )
        pfm_user.reload
        expect(
          pfm_user.first_name
        ).to_not eq 'Apples and Cinnamon and Welsh Rarebit'
      end

      it 'disallows first names with numbers' do
        expect(pfm_user.first_name).to_not eq 'Zeta 1'
        expect(subject.resolve(first_name: 'Zeta 1')).to eq OpenStruct.new(
             user: nil,
             errors: [
               {
                 path: %w[attributes firstName],
                 message:
                   'Sorry, we only allow letters, apostrophes or dashes in your first name.'
               }
             ]
           )
        pfm_user.reload
        expect(pfm_user.first_name).to_not eq 'Zeta 1'
      end

      it 'disallows very long last names' do
        expect(
          pfm_user.last_name
        ).to_not eq 'Caramel Apples and very very Spooooky Ghosts'
        expect(
          subject.resolve(
            last_name: 'Caramel Apples and very very Spooooky Ghosts'
          )
        ).to eq OpenStruct.new(
             user: nil,
             errors: [
               {
                 path: %w[attributes lastName],
                 message:
                   "Sorry, last name cannot be longer than #{::Profile::MAX_NAME_LENGTH} characters."
               }
             ]
           )
        pfm_user.reload
        expect(
          pfm_user.last_name
        ).to_not eq 'Caramel Apples and very very Spooooky Ghosts'
      end

      it 'disallows last names with numbers' do
        expect(pfm_user.last_name).to_not eq 'Zeta 1'
        expect(subject.resolve(last_name: 'Zeta 1')).to eq OpenStruct.new(
             user: nil,
             errors: [
               {
                 path: %w[attributes lastName],
                 message:
                   'Sorry, we only allow letters, apostrophes or dashes in your last name.'
               }
             ]
           )
        pfm_user.reload
        expect(pfm_user.last_name).to_not eq 'Zeta 1'
      end

      it 'wont update the pfm_user with blank values' do
        args = { email: '', first_name: '', last_name: '', phone_number: '' }

        args.map { |k, v| expect(pfm_user.send(k)).to_not eq v }
        expect(subject.resolve(args)).to eq OpenStruct.new(
             user: partner,
             errors: []
           )
        pfm_user.reload
        args.map { |k, v| expect(pfm_user.send(k)).to_not eq v }
      end

      it 'wont update the pfm_user with null values' do
        args = {
          email: nil,
          first_name: nil,
          last_name: nil,
          phone_number: nil
        }

        args.map { |k, v| expect(pfm_user.send(k)).to_not eq v }
        expect(subject.resolve(args)).to eq OpenStruct.new(
             user: partner,
             errors: []
           )
        pfm_user.reload
        args.map { |k, v| expect(pfm_user.send(k)).to_not eq v }
      end

      # it 'defaults the mailing address to the street address when provided' do
      #   args = {
      #     street_address_1: '123 My Rd',
      #     street_address_2: 'Apt 2',
      #     city: 'San Francisco',
      #     state: 'CA',
      #     zipcode: '94350'
      #   }
      #   expect(
      #     subject.resolve(args.merge(skip_address_verify: true))
      #   ).to eq OpenStruct.new(user: partner, errors: [])

      #   partner.profile.reload
      #   expect(partner.profile.street_address_1).to eq args[:street_address_1]
      #   expect(partner.profile.street_address_2).to eq args[:street_address_2]
      #   expect(partner.profile.city).to eq args[:city]
      #   expect(partner.profile.state).to eq args[:state]
      #   expect(partner.profile.zipcode).to eq args[:zipcode]
      #   expect(partner.profile.mailing_street_address_1).to eq args[
      #        :street_address_1
      #      ]
      #   expect(partner.profile.mailing_street_address_2).to eq args[
      #        :street_address_2
      #      ]
      #   expect(partner.profile.mailing_city).to eq args[:city]
      #   expect(partner.profile.mailing_state).to eq args[:state]
      #   expect(partner.profile.mailing_zipcode).to eq args[:zipcode]
      # end

      context 'legal_first_name is already set' do
        let(:legal_first_name) { 'Charles' }
        before do
          partner.pfm_user.update!(first_name: legal_first_name)
          partner.profile.update!(legal_first_name: legal_first_name)
        end

        it 'wont propagate name changes' do
          subject.resolve(first_name: 'Chuck')
          expect(partner.reload.first_name).to eq 'Chuck'
          expect(partner.profile.reload.legal_first_name).to eq legal_first_name
        end
      end

      it 'returns an error for a bad date of birth' do
        r = subject.resolve(date_of_birth: '2021-02-29')
        expect(r.user).to eq nil
        expect(r.errors).to eq [
             {
               path: %w[attributes dateOfBirth],
               message: 'Date of birth must be an actual valid date.'
             }
           ]
      end

      it 'wont update the profile with blank values' do
        args = {
          legal_first_name: '',
          date_of_birth: '',
          occupation: '',
          source_of_income: '',
          individual_annual_income: '',
          pay_frequency: '',
          ssn: ''
        }

        args.map { |k, v| expect(partner.profile.send(k)).to_not eq v }
        expect(subject.resolve(args)).to eq OpenStruct.new(
             user: partner,
             errors: []
           )
        partner.profile.reload
        args.map { |k, v| expect(partner.profile.send(k)).to_not eq v }
      end

      it 'returns an error for a restricted SSN' do
        allow(Trackers::AnalyticsEventJob).to receive(
          :perform_later
        ).and_return true
        expect(ENV).to receive(:[])
          .with('RESTRICTED_SSNS')
          .at_least(1)
          .times.and_return '123-12-1234,123-12-1235'
        r = subject.resolve({ ssn: '123-12-1234' })
        expect(r.user).to_not eq nil
        expect(r.errors).to eq [
             { path: %w[attributes ssn], message: 'Is not a valid SSN' }
           ]
      end

      it 'wont update the profile with null values' do
        partner.profile.update(
          legal_first_name: 'David',
          date_of_birth: Date.current.to_s,
          occupation: 'dev',
          source_of_income: 'paycheck',
          individual_annual_income: '10,000',
          pay_frequency: 'bi-weekly',
          ssn: '111-11-1111'
        )

        args = {
          legal_first_name: nil,
          date_of_birth: nil,
          occupation: nil,
          source_of_income: nil,
          individual_annual_income: nil,
          pay_frequency: nil,
          ssn: nil
        }

        args.map { |k, v| expect(partner.profile.send(k)).to_not eq v }
        expect(subject.resolve(args)).to eq OpenStruct.new(
             user: partner,
             errors: []
           )
        partner.profile.reload
        args.map { |k, v| expect(partner.profile.send(k)).to_not eq v }
      end

      context 'address verification' do
        it 'returns an error if the city is too long' do
          expect(
            subject.resolve(
              args.merge(
                for_fbo_opt_in: false,
                city: 'this is one long city that is longer than the limit'
              )
            )
          ).to eq OpenStruct.new(
               user: user,
               errors: [
                 {
                   path: %w[attributes city],
                   message:
                     'City names must be 18 characters or less. Please use the shortened version.'
                 }
               ]
             )
        end
        it 'returns an error if the street address is blank' do
          expect(
            subject.resolve(
              city: 'Seedy',
              state: 'NY',
              street_address_1: '   ',
              zipcode: '11231'
            )
          ).to eq OpenStruct.new(
               user: user,
               errors: [
                 {
                   path: %w[attributes streetAddress1],
                   message: 'Street address cannot be blank.'
                 }
               ]
             )
        end

        it 'returns an error if the city is blank' do
          expect(
            subject.resolve(
              city: ' ',
              state: 'NY',
              street_address_1: '123 Street',
              zipcode: '11231'
            )
          ).to eq OpenStruct.new(
               user: user,
               errors: [
                 {
                   path: %w[attributes city],
                   message: 'City name cannot be blank.'
                 }
               ]
             )
        end
        it 'doesnt try to verify if all address fields are not present' do
          expect(Address::Verifier).to_not receive(:new)
          expect(subject).to receive(:args_includes_address?).and_return false
          subject.resolve
        end

        it 'does try and verify if all address fields are present and its not being skipped' do
          verifier =
            Address::Verifier.new(
              street_address_one: '',
              city: '',
              state: '',
              zipcode: ''
            )
          expect(verifier).to receive(:verified?).and_return true
          expect(Address::Verifier).to receive(:new).and_return verifier
          expect(subject).to receive(:args_includes_address?).and_return true
          subject.resolve(city: '123', street_address_1: '456')
        end

        it 'doesnt try and verify all address fields are present but its being skipped' do
          expect(Address::Verifier).to_not receive(:new)
          expect(subject).to receive(:args_includes_address?).and_return true
          subject.resolve(
            city: '123',
            street_address_1: '456',
            skip_address_verify: true
          )
        end
      end
    end
  end

  describe '#args_includes_address?' do
    let(:args) do
      {
        street_address_1: '915 Broadway St',
        city: 'New York',
        state: 'New York',
        zipcode: '10010'
      }
    end
    it 'expects an argument' do
      expect { subject.args_includes_address? }.to raise_error ArgumentError
    end

    it 'returns true if all address fields are present' do
      expect(subject.args_includes_address?(args)).to eq true
    end

    %i[street_address_1 city state zipcode].map do |attr|
      it "returns false if the #{attr} is missing" do
        args.delete(attr)
        expect(subject.args_includes_address?(args)).to eq false
        args[attr] = ''
        expect(subject.args_includes_address?(args)).to eq true
      end
    end

    it 'returns false if street address1 is missing' do
      args.delete(:street_address_1)
      expect(subject.args_includes_address?(args)).to eq false
      args[:street_address1] = ''
      expect(subject.args_includes_address?(args)).to eq true
    end
  end
end
