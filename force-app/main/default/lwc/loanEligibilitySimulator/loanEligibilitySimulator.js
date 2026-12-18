import { LightningElement, api, wire } from 'lwc';
import getApplicationFinancials from '@salesforce/apex/LoanEligibilityController.getApplicationFinancials';
import { updateRecord } from 'lightning/uiRecordApi';
import { refreshApex } from '@salesforce/apex';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class LoanEligibilitySimulator extends LightningElement {
    @api recordId;
    loanAmount; tenureMonths; interestRate; monthlyIncome; existingEmi; maxDti; risk;
    errorMessage; isLoading = true; isSaving = false; wiredResult;
    @wire(getApplicationFinancials, { recordId: '$recordId' })
    wiredFinancials(result) {
        this.wiredResult = result;
        const { data, error } = result;
        if (data) {
            this.loanAmount = data.requestedAmount;
            this.tenureMonths = data.tenureMonths;
            this.interestRate = data.interestRate;
            this.monthlyIncome = data.monthlyIncome;
            this.existingEmi = data.existingEmi;
            this.maxDti = data.maxDtiPercent;
            this.risk = data.indicativeRisk;
            this.isLoading = false;
            this.errorMessage = undefined;
        } else if (error) {
            this.isLoading = false;
            this.errorMessage = 'Application financials are unavailable or restricted.';
        }
    }
    handleAmountChange(e) { this.loanAmount = Number(e.target.value); }
    handleTenureChange(e) { this.tenureMonths = Number(e.target.value); }
    handleRateChange(e) { this.interestRate = Number(e.target.value); }
    get missingData() { return this.loanAmount == null || this.tenureMonths == null || this.interestRate == null; }
    get disableSave() { return this.isSaving || this.isLoading || !!this.errorMessage || this.missingData || this.loanAmount <= 0 || this.tenureMonths < 6 || this.tenureMonths > 84 || this.interestRate < 0; }
    get calculatedEmi() {
        if (this.missingData || this.tenureMonths <= 0) return null;
        const r = this.interestRate / 1200, n = this.tenureMonths, p = this.loanAmount;
        const f = Math.pow(1 + r, n);
        return r === 0 ? p / n : p * r * f / (f - 1);
    }
    get projectedDtiPercent() {
        if (!(this.monthlyIncome > 0) || this.existingEmi == null || this.calculatedEmi == null) return 'Unavailable';
        return ((this.existingEmi + this.calculatedEmi) * 100 / this.monthlyIncome).toFixed(1) + '%';
    }
    get maxEligibleAmount() {
        if (!(this.monthlyIncome > 0) || this.existingEmi == null || this.missingData || this.maxDti == null) return null;
        const available = Math.max(0, this.monthlyIncome * this.maxDti / 100 - this.existingEmi);
        const r = this.interestRate / 1200, n = this.tenureMonths, f = Math.pow(1 + r,n);
        return r === 0 ? available * n : available * (f - 1) / (r * f);
    }
    get showInputs() { return !this.isLoading && !this.errorMessage; }
    async saveTerms() {
        this.isSaving = true;
        try {
            await updateRecord({ fields: {
                Id: this.recordId, Requested_Amount__c: this.loanAmount, Tenure_Months__c: this.tenureMonths,
                Agreed_Interest_Rate__c: this.interestRate
            }});
            await refreshApex(this.wiredResult);
            this.dispatchEvent(new ShowToastEvent({title:'Draft terms saved',message:'Loan terms updated. Sanction is a separate review.',variant:'success'}));
        } catch(error) {
            this.dispatchEvent(new ShowToastEvent({title:'Unable to save terms',message:error?.body?.message || 'Check permissions and loan stage.',variant:'error'}));
        } finally { this.isSaving = false; }
    }
}
