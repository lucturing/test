module April
  class FilingDataParser
    attr_reader :data

    def initialize(data:)
      @data = data
    end

    def normalize(h)
      h.map do |k, v|
        v2 =
          if v.is_a?(String)
            clean = v.gsub(/\"/, '')
            clean == 'null' ? nil : clean
          else
            v
          end
        [k, v]
      end.to_h
    end

    # April gives crappy JSON in JSON responses
    def operational_data
      @operational_data ||= normalize(data['operational'])
    end

    def computed_data
      @computed_data ||= normalize(data['computed'])
    end

    def state_status
      operational_data['stateReturnStatus']
    end

    def state_tax_liability
      # positive for refund, neg for taxes due.
      computed_data['stateTaxLiability']
    end

    def state_submission_date
      if operational_data['lastStateSubmissionDate'].present?
        Time.at(operational_data['lastStateSubmissionDate'].to_f)
      else
        operational_data['lastStateSubmissionDate']
      end
    end

    def fed_submission_date
      if operational_data['lastStateSubmissionDate'].present?
        Time.at(operational_data['lastStateSubmissionDate'].to_f)
      else
        operational_data['lastStateSubmissionDate']
      end
    end

    def fed_status
      operational_data['federalReturnStatus']
    end

    def fed_tax_liability
      # positiv efor refund, neg for taxes due.
      computed_data['federalTaxLiability']
    end

    def filing_status
      computed_data['filingStatus']
    end

    def filing_state
      computed_data['stateFiledIn']
    end

    def filing_state_taxes?
      [true, 'true', 'TRUE', 'null', nil].include?(
        computed_data['isFilingStateTaxes']
      )
    end

    def all_accepted?
      state_status == 'ACCEPTED' && fed_status == 'ACCEPTED'
    end

    def federal_accepted?
      fed_status == 'ACCEPTED'
    end

    def atleast_one_filed?
      state_status == 'FILED' || fed_status == 'FILED'
    end

    def atleast_one_rejected?
      state_status == 'REJECTED' || fed_status == 'REJECTED'
    end

    def atleast_one_in_progress?
      state_status == 'QUESTIONNAIRE_IN_PROGRESS' ||
        fed_status == 'QUESTIONNAIRE_IN_PROGRESS'
    end

    def atleast_one_canceled?
      state_status == 'CANCELLED_BY_USER' || fed_status == 'CANCELLED_BY_USER'
    end
  end
end

# {"raw"=>
#     "{\"bankAccounts\": [{\"accountNickName\": \"Splinter's Checking\", \"accountNumber\": \"1111111\", \"accountType\": \"CHECKING\", \"routingNumber\": \"2222222\"}, {\"accountNickName\": \"Splinter's Jar\", \"accountNumber\": \"3333333\", \"accountType\": \"SAVINGS\", \"routingNumber\": \"4444444\"}], \"businesses\": [{\"accountingMethod\": \"CASH\", \"address\": {\"addressLine1\": \"Sewer under Madison 488\", \"addressLine2\": \"Suite 5\", \"city\": \"New-York\", \"country\": \"UNITED_STATES\", \"state\": \"NY\", \"zipCode\": \"10022\"}, \"businessExpenses\": {\"advertisingAmt\": 2000, \"commissionsAndFeesAmt\": 0, \"contractLaborAmt\": 0, \"employeeBenefitProgramAmt\": 0, \"employmentCredits\": 0, \"homeBusinessUseSquareFootage\": 34, \"insuranceAmt\": 5000, \"legalAndProfessionalServiceAmt\": 100, \"machineryAndEquipmentRentAmt\": 200, \"mortgageInterestPaidBanksAmt\": 0, \"nonRestaurantMealsAmt\": 0, \"officeExpensesAmt\": 399, \"otherBusinessPropertyRentAmt\": 0, \"otherExpenses\": [{\"otherExpenseAmt\": 100, \"otherExpenseDescription\": \"Combat training\"}], \"otherInterestAmt\": 0, \"pensionProfitSharingPlansAmt\": 0, \"reparisAndmaintenanceAmt\": 0, \"restaurantMealsAmt\": 0, \"suppliesAmt\": 12000, \"taxesAndLicensesAmt\": 1000, \"travelAmt\": 0, \"utilitiesAmt\": 0, \"wages\": 11000}, \"businessGoods\": {\"costOfLaborAmt\": 100, \"inventoryPurchasedDuringYear\": 1000, \"isChangeInInventoryValuationMethod\": false}, \"businessVehicles\": {\"expensesActualVehicleExpensesTollsParkingFees\": 0, \"isBusinessVehicleAvailableForPersonalUse\": false, \"isEvidenceToSupportMileageDeductionExists\": true, \"isEvidenceToSupportMileageDeductionWritten\": true, \"mileageAllocationBusiness\": 100, \"mileageAllocationCommuting\": 0, \"mileageAllocationOther\": 0}, \"isTaxpayerMateriallyParticipatingInBusiness\": true, \"name\": \"Undergorund Pizza\", \"totalGrossReceiptsAmt\": 34523}], \"credits\": {\"isClaimingDependentCareCredit\": true, \"isClaimingEITC\": true, \"isClaimingEducationCredits\": true, \"isClaimingHomeOwnerCredit\": false, \"isClaimingPTC\": false}, \"deductions\": {\"isCapitalLossExistInTaxYear\": true, \"isPayingInvestmentInterest\": false, \"isPayingMedicalExpenses\": true, \"isPayingMortgageInterest\": false, \"isPayingStudentLoanInterest\": true}, \"dependents\": [{\"ITIN\": \"944744444\", \"SSN\": \"444444444\", \"dateOfBirth\": \"2020-09-19\", \"firstName\": \"Leonardo\", \"homeAddress\": {\"addressLine1\": \"Sewer under Madison 488\", \"addressLine2\": \"Suite 4\", \"city\": \"New-York\", \"country\": \"UNITED_STATES\", \"state\": \"NY\", \"zipCode\": \"10022\"}, \"lastName\": \"Turtle\", \"middleName\": \"\", \"relationshipToFiler\": \"FOSTER_CHILD\"}, {\"ITIN\": \"944744445\", \"SSN\": \"444444445\", \"dateOfBirth\": \"2020-09-19\", \"firstName\": \"Michelangelo\", \"homeAddress\": {\"addressLine1\": \"Sewer under Madison 488\", \"addressLine2\": \"Suite 4\", \"city\": \"New-York\", \"country\": \"UNITED_STATES\", \"state\": \"NY\", \"zipCode\": \"10022\"}, \"lastName\": \"Turtle\", \"middleName\": \"\", \"relationshipToFiler\": \"FOSTER_CHILD\"}], \"income\": {\"dividendsIncome\": 0, \"employers\": [{\"EIN\": \"333333333\", \"address\": {\"addressLine1\": \"488 Madison Avenue\", \"addressLine2\": \"Floor 11, Apt 4\", \"city\": \"New-York\", \"country\": \"UNITED_STATES\", \"state\": \"NY\", \"zipCode\": \"10022\"}, \"name\": \"Channel6\", \"payroll\": {\"YTDGrossAmount\": 45000, \"YTDNetAmount\": 30000, \"YTDTotalDeductions\": 7000, \"jobStartedMidYearAnnualEstimatedSalary\": 67500, \"jobStartedMidYearFirstPayPeriodEndDate\": \"2022-06-30\", \"jobStartedMidYearStartDate\": \"2022-06-01\", \"mostRecentPaydate\": \"2022-08-01\", \"paycheckFrequency\": \"MONTHLY\", \"paycheckGrossAmount\": 5625, \"paycheckNetAmount\": 4000, \"payrollDeductions\": [{\"YTDAmount\": 3465.84, \"amount\": 433.23, \"category\": \"taxes\", \"label\": \"Federal Income Tax\"}, {\"YTDAmount\": 976.72, \"amount\": 122.09, \"category\": \"taxes\", \"label\": \"State Income Tax\"}]}}], \"interestIncome\": 2923.34, \"retirementIncome\": 0, \"selfEmploymentIncome\": 10, \"unemploymentIncome\": 0}, \"lifeEvents\": {\"employment\": [\"SALARIED\", \"GIG\"], \"expensesPaid\": [\"MORTGAGE\", \"CHILDCARE\"], \"incomeGenerated\": [\"GAMBLING\", \"INVESTMENTS\"], \"taxMajorEvents\": [\"NEW_DEPENDENT\"]}, \"spouse\": {\"ITIN\": \"911711111\", \"SSN\": \"222222222\", \"dateOfBirth\": \"1990-10-02\", \"firstName\": \"Shredder\", \"homeAddress\": {\"addressLine1\": \"Technodrom\", \"addressLine2\": \"Floor 34, Apt 5.\", \"city\": \"New-York\", \"country\": \"UNITED_STATES\", \"state\": \"NY\", \"zipCode\": \"10022\"}, \"lastName\": \"Orokusaki\", \"middleName\": \"Villain\"}, \"taxpayer\": {\"ITIN\": \"900700000\", \"SSN\": \"111111111\", \"dateOfBirth\": \"198-10-08\", \"firstName\": \"Master\", \"homeAddress\": {\"addressLine1\": \"Sewer under Madison 488\", \"addressLine2\": \"Suite 4\", \"city\": \"New-York\", \"country\": \"UNITED_STATES\", \"state\": \"NY\", \"zipCode\": \"10022\"}, \"lastName\": \"Splinter\", \"mailingAddress\": {\"addressLine1\": \"\", \"addressLine2\": \"\", \"city\": \"New-York\", \"country\": \"UNITED_STATES\", \"state\": \"NY\", \"zipCode\": \"10022\"}, \"maritalStatus\": \"MARRIED\", \"middleName\": \"Hero\"}}",

#    "operational"=>{"stateReturnStatus"=>"\"FILED\"", "federalReturnStatus"=>"\"ACCEPTED\"", "lastFederalSubmissionDate"=>"\"2023-01-17\"", "lastStateSubmissionDate"=>"\"2023-01-18\""},

#    "computed"=>{"stateFiledIn"=>"\"NY\"", "federalTaxLiability"=>"2048", "filingStatus"=>"\"MARRIED_FILING_JOINTLY\"", "stateTaxLiability"=>"1024"}},
