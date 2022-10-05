require 'rails_helper'

describe Mutations::EditUser do
  let(:user) { create(:user) }
  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  let(:existing_user) { create(:user) }
  let!(:existing_invitation) do
    create(
      :invitation,
      sender: existing_user,
      email: 'pastafoccachio@gmail.com',
      phone_number: '6461353872',
      claimed_at: nil
    )
  end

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
      let(:pfm_user) { user.pfm_user }
      let(:args) do
        {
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
          for_fbo_opt_in: true,
          mailing_zipcode: '12486'
        }
      end

      context 'submitting ssn' do
        let(:ssn) { '123456789' }
        let(:response) { subject.resolve(ssn: ssn) }

        it 'sets the SSN fields correctly' do
          expect { response }.to(
            change do
                [
                  user.profile.decrypted_ssn(decrypter: user),
                  user.profile.ssn_token,
                  user.profile.ssn_last_4
                ]
              end
              .from([nil, nil, nil])
              .to([ssn, nil, '6789'])
          )
        end
      end

      context 'using ssn token' do
        let(:token) { 'tkn_lolhiitsamemario' }
        let(:last_4) { '0123' }
        let(:response) { subject.resolve(ssn_token: token, ssn_last_4: last_4) }

        it 'sets the SSN fields correctly' do
          expect { response }.to(
            change do
                [
                  user.profile.decrypted_ssn(decrypter: user),
                  user.profile.ssn_token,
                  user.profile.ssn_last_4
                ]
              end
              .from([nil, nil, nil])
              .to([nil, token, last_4])
          )
        end
      end

      context 'missing ssn info' do
        let(:response) do
          subject.resolve(ssn_token: nil, ssn_last_4: '1234', ssn: nil)
        end

        it 'logs an error' do
          expect { response }.to(change { ErrorLog.count })
          expect(ErrorLog.last).to have_attributes(
            location: "#{Users::ProfileUpdater.name}#update_ssn_fields",
            message: 'SSN information is incomplete.',
            data: {
              'provided_keys' => {
                'ssn_token' => false,
                'ssn_last_4' => true,
                'ssn' => false
              }
            },
            source: user.profile
          )
        end
      end

      it 'raises an error when the first name is invalid' do
        expect(
          subject.resolve(first_name: "') UNION ALL select NULL --")
        ).to eq OpenStruct.new(
             user: nil,
             errors: [
               {
                 path: %w[attributes firstName],
                 message:
                   'Sorry, we only allow letters, apostrophes or dashes in your first name.'
               }
             ]
           )
      end

      it 'raises an error if the phone number is already in use by an existing user' do
        existing_user.pfm_user.update(phone_number: '(917) 232-6781')
        expect(subject.resolve(phone_number: '9172326781')).to eq OpenStruct
             .new(
             user: nil,
             errors: [
               {
                 path: %w[attributes phoneNumber],
                 message: 'That phone number is already in-use.'
               }
             ]
           )
      end

      it 'raises an error if the phone number is already in use by an existing invitation' do
        expect(subject.resolve(phone_number: '6461353872')).to eq OpenStruct
             .new(
             user: nil,
             errors: [
               {
                 path: %w[attributes phoneNumber],
                 message: 'That phone number has an unclaimed invitation.'
               }
             ]
           )
      end

      it 'allows an apostrophe in the first and last name' do
        response = subject.resolve(first_name: "H'an", last_name: 'S’olo')
        expect(response.errors).to eq []
        expect(response.user.first_name).to eq "H'an"
        expect(response.user.last_name).to eq "S'olo"
      end

      it 'raises an error when the last name is invalid' do
        expect(
          subject.resolve(last_name: "') UNION ALL select NULL --")
        ).to eq OpenStruct.new(
             user: nil,
             errors: [
               {
                 path: %w[attributes lastName],
                 message:
                   'Sorry, we only allow letters, apostrophes or dashes in your last name.'
               }
             ]
           )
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
             user: user,
             errors: []
           )
        pfm_user.reload
        args.map { |k, v| expect(pfm_user.send(k)).to eq v }
      end

      it 'allows hyphenated names' do
        args = { first_name: 'Zeta-Multiname', last_name: 'User-Multiname' }

        args.map { |k, v| expect(pfm_user.send(k)).to_not eq v }
        expect(subject.resolve(args)).to eq OpenStruct.new(
             user: user,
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

      it 'disallows team names with an empty string' do
        expect(subject.resolve(team_name: ' ')).to eq OpenStruct.new(
             user: nil,
             errors: [
               {
                 path: %w[attributes teamName],
                 message: 'Sorry, your team name must be entered.'
               }
             ]
           )
      end

      it 'wont update the pfm_user with blank values' do
        expect(subject.resolve(email: '')).to eq OpenStruct.new(
             user: user,
             errors: []
           )
        expect(subject.resolve(phone_number: '')).to eq OpenStruct.new(
             user: user,
             errors: []
           )
        expect(subject.resolve(first_name: '')).to eq OpenStruct.new(
             user: nil,
             errors: [
               {
                 path: %w[attributes firstName],
                 message:
                   'Sorry, we only allow letters, apostrophes or dashes in your first name.'
               }
             ]
           )
        expect(subject.resolve(last_name: '')).to eq OpenStruct.new(
             user: nil,
             errors: [
               {
                 path: %w[attributes lastName],
                 message:
                   'Sorry, we only allow letters, apostrophes or dashes in your last name.'
               }
             ]
           )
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
             user: user,
             errors: []
           )
        pfm_user.reload
        args.map { |k, v| expect(pfm_user.send(k)).to_not eq v }
      end

      it 'tracks the FTEs a user has seen' do
        expect(user.seen_ftes).to eq []
        subject.resolve(seen_ftes: %w[savings onboarding])
        expect(user.reload.seen_ftes).to eq %w[savings onboarding]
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
      #   ).to eq OpenStruct.new(user: user, errors: [])

      #   user.profile.reload
      #   expect(user.profile.mailing_street_address_1).to eq args[
      #        :street_address_1
      #      ]
      #   expect(user.profile.mailing_street_address_2).to eq args[
      #        :street_address_2
      #      ]
      #   expect(user.profile.mailing_city).to eq args[:city]
      #   expect(user.profile.mailing_state).to eq args[:state]
      #   expect(user.profile.mailing_zipcode).to eq args[:zipcode]
      # end

      context 'with legal_first_name and first_name' do
        it 'updates the legal_first_name on the user profile and updates the name on pfm_user' do
          args = { legal_first_name: 'Jeffrey', first_name: 'Jeff' }
          expect(
            subject.resolve(args.merge(skip_address_verify: true))
          ).to eq OpenStruct.new(user: user, errors: [])
          expect(user.reload.profile.legal_first_name).to eq args[
               :legal_first_name
             ]
          expect(user.reload.pfm_user.first_name).to eq args[:first_name]
        end
      end

      it 'updates expected attribute on the user profile' do
        args = {
          legal_first_name: 'Aimee',
          first_name: 'Aim',
          street_address_1: '123 My Rd',
          street_address_2: 'Apt 2',
          city: 'San Francisco',
          state: 'CA',
          zipcode: '94350',
          date_of_birth: Date.current.to_s,
          ssn: '111-11-1111',
          pending_partner_date_of_birth: '2000-01-01',
          pending_partner_first_name: 'Hello',
          pending_partner_last_name: 'There',
          mailing_street_address_1: '456 My Rd',
          mailing_street_address_2: 'Box 213',
          mailing_city: 'San Bernadino',
          mailing_state: 'CA',
          mailing_zipcode: '94351'
        }

        expect(user.profile).to_not have_attributes(
                                      args.except(
                                        :legal_first_name,
                                        :first_name,
                                        :pending_partner_date_of_birth,
                                        :pending_partner_first_name,
                                        :pending_partner_last_name
                                      )
                                    )

        expect(user).to_not have_attributes(
                              pending_partner_date_of_birth:
                                args[:pending_partner_date_of_birth],
                              pending_partner_first_name:
                                args[:pending_partner_first_name],
                              pending_partner_last_name:
                                args[:pending_partner_last_name]
                            )

        expect(
          subject.resolve(args.merge(skip_address_verify: true))
        ).to eq OpenStruct.new(user: user, errors: [])

        user.profile.reload

        expect(user.profile.legal_first_name).to eq args[:legal_first_name]
        expect(user.profile.date_of_birth.to_s).to eq args[:date_of_birth]
        expect(user.profile.decrypted_ssn(decrypter: user)).to eq args[:ssn]
        expect(user.profile.ssn_last_4).to eq '1111'
        expect(user.profile).to have_attributes(
          args.except(
            :first_name,
            :date_of_birth,
            :ssn,
            :pending_partner_date_of_birth,
            :pending_partner_first_name,
            :pending_partner_last_name
          )
        )

        expect(user.pending_partner_date_of_birth.to_s).to eq(
          args[:pending_partner_date_of_birth]
        )

        expect(user).to have_attributes(
          pending_partner_first_name: args[:pending_partner_first_name],
          pending_partner_last_name: args[:pending_partner_last_name]
        )
      end

      context 'with a very long pending partner first name' do
        it 'returns an error' do
          expect(
            subject.resolve(
              pending_partner_first_name:
                'Licorice twizzlers red vines good n plenty'
            )
          ).to have_attributes(
            user: nil,
            errors: [
              {
                message:
                  "Sorry, your partner's first name cannot be longer than 35 characters.",
                path: %w[attributes pendingPartnerFirstName]
              }
            ]
          )
        end
      end

      context 'with a very long pending partner first name' do
        it 'returns an error' do
          expect(
            subject.resolve(
              pending_partner_last_name:
                'Reeses puffs boo berry count chocula capn crunch'
            )
          ).to have_attributes(
            user: nil,
            errors: [
              {
                message:
                  "Sorry, your partner's last name cannot be longer than 35 characters.",
                path: %w[attributes pendingPartnerLastName]
              }
            ]
          )
        end
      end

      context 'legal_first_name is already set' do
        let(:legal_first_name) { 'Charles' }
        before do
          user.pfm_user.update!(first_name: legal_first_name)
          user.profile.update!(legal_first_name: legal_first_name)
        end

        it 'wont propagate name changes' do
          subject.resolve(first_name: 'Chuck')
          expect(user.reload.first_name).to eq 'Chuck'
          expect(user.profile.reload.legal_first_name).to eq legal_first_name
        end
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

        args.map { |k, v| expect(user.profile.send(k)).to_not eq v }
        expect(subject.resolve(args)).to eq OpenStruct.new(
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

      it 'returns an error for a restricted SSN' do
        allow(Trackers::AnalyticsEventJob).to receive(
          :perform_later
        ).and_return true
        allow(Trackers::ProfileSyncJob).to receive(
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
        user.profile.update(
          legal_first_name: 'David',
          date_of_birth: Date.current.to_s,
          ssn: '111-11-1111'
        )

        args = { legal_first_name: nil, date_of_birth: nil, ssn: nil }

        args.map { |k, v| expect(user.profile.send(k)).to_not eq v }
        expect(subject.resolve(args)).to eq OpenStruct.new(
             user: user,
             errors: []
           )
        user.profile.reload
        args.map { |k, v| expect(user.profile.send(k)).to_not eq v }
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
          subject.resolve(skip_address_verify: true)
        end

        it 'doesnt try and verify all address fields are present but its being skipped (as a string)' do
          expect(Address::Verifier).to_not receive(:new)
          expect(subject).to receive(:args_includes_address?).and_return true
          subject.resolve(skip_address_verify: 'true')
        end
      end

      context 'preferences' do
        it 'updates the user preferences' do
          expect(user.preferences).to eq({})
          r = subject.resolve(preferences: { foo: 'bar' }.to_json)
          expect(r.user.preferences).to eq({ 'foo' => 'bar' })
          expect(user.reload.preferences).to eq({ 'foo' => 'bar' })
        end

        it 'safely handles malformed json strings' do
          expect { subject.resolve(preferences: '{') }.to_not raise_error
        end
      end

      context 'timezone setting' do
        let(:args) { { timezone: 'America/Halifax' } }

        it 'updates the timzone when valid' do
          subject.resolve(args)
          expect(user.timezone).to eq('America/Halifax')
        end

        it 'does not update the timezone when invalid' do
          user.update(timezone: 'America/New_York')
          expect { subject.resolve(timezone: 'cats') }.to_not change {
                          user.reload.timezone
                        }
        end
      end
    end

    context 'attestation' do
      let(:args) { { dec_2021_attested: true } }

      it 'updates the attestation' do
        subject.resolve(args)
        expect(user.reload.profile.dec_2021_attestation_at).to_not eq nil
      end

      it 'does not update the timestamp when already set' do
        t = Time.current
        user.profile.update(dec_2021_attestation_at: t)
        expect { subject.resolve(dec_2021_attested: true) }.to_not change {
                        user.reload.profile.dec_2021_attestation_at
                      }
      end
    end

    context 'store review prompt recorded' do
      let(:args) { { store_review_prompted: true } }
      it 'updates the related timestamp' do
        expect { subject.resolve(args) }.to change {
            user.reload.store_review_prompted_at
          }
          .from(nil)
          .to(a_kind_of(Time))
      end

      context 'when timestamp is already set' do
        let(:existing_timestamp) { 3.days.ago.beginning_of_minute }

        before { user.update(store_review_prompted_at: existing_timestamp) }

        it 'overrides the related timestamp' do
          Timecop.freeze(Time.current.beginning_of_minute) do
            expect { subject.resolve(args) }.to change {
                user.reload.store_review_prompted_at
              }
              .from(existing_timestamp)
              .to(Time.current)
          end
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
      it "returns false if the #{attr} is missing from the args" do
        test_args = args.except(attr.to_sym)
        expect(subject.args_includes_address?(test_args)).to eq false
        test_args[attr] = ''
        expect(subject.args_includes_address?(test_args)).to eq true
      end
    end

    it 'returns false if street address1 is missing from the args' do
      args.delete(:street_address_1)
      expect(subject.args_includes_address?(args)).to eq false
      args[:street_address1] = ''
      expect(subject.args_includes_address?(args)).to eq true
    end
  end
end
