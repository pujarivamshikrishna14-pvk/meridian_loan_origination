import { LightningElement, wire } from 'lwc';
import getSummary from '@salesforce/apex/MeridianPipelineController.getSummary';
import { refreshApex } from '@salesforce/apex';
export default class MeridianPipeline extends LightningElement {
    data;error;result;loading=true;
    @wire(getSummary) wired(result) {
        this.result=result;
        if (result.data) {this.data=result.data;this.error=undefined;this.loading=false;}
        else if(result.error){this.error='Unable to retrieve portfolio metrics with your access.';this.loading=false;}
    }
    get statuses(){return (this.data?.statuses||[]).map(r=>({...r,style:'width:'+ (this.data.total?100*r.count/this.data.total:0)+'%'}));}
    get branches(){return (this.data?.branches||[]).map(r=>({...r,displayRate:r.approvalRate==null?'No decisions':Number(r.approvalRate).toFixed(1)+'%'}));}
    async refresh(){this.loading=true;try{await refreshApex(this.result);}finally{this.loading=false;}}
}
