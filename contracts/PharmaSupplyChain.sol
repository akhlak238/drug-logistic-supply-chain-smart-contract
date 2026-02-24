//SPDX-License-Identifier:No
pragma solidity ^0.8.19;

contract PharmaStorage{
    address public immutable owner;
    enum DrugStatus {
        Manufactured,
        InTransitToDistributor,
        ReceivedByDistributor,
        InTransitToPharmacy,
        ReceivedByPharmacy,
        DispensedToHospital,
        ReceivedByHospital,
        DispensedToPatient,
        Recalled,
        Sold
    }

    enum Role {None, Manufacturer, Distributor, Pharmacy, Hospital, Patient, Regulator}

    struct Drug{
        uint256 drugId;
        string name;
        string batchNumber;
        uint256 manufacturingDate;
        uint256 expireDate;
        uint256 quantity;
        address manufacturer;
        address currentOwner;
        bool isActive;
    }
    struct TransferRecord{
        address from;
        address to;
        uint256 price;
        uint256 transferTime;
    }
    struct StatusUpdate{
        DrugStatus status;
        uint256 updatedTime;
        address updatedBy;
    }

    address public supplyContract;

    uint256 drugsCounter;
    //drugId to Drug
    mapping(uint256=>Drug) public drugs;
    //drugId to transferRecords
    mapping(uint256=>TransferRecord[]) public transferHistory;
    //drugId to DrugStatus
    mapping(uint256=>DrugStatus) public drugStatus;
    //drugId to price
    mapping(uint256=>uint256) drugPrice;
    //drugId to StatusUpdate records
    mapping(uint256=>StatusUpdate[]) public drugStatusHistory;
    //unique batchNumber to bool
    mapping(string=>bool) public isBatch;

    mapping(address=>Role) public roles;
    //address to balance
    // mapping(address=>uint256) public balances;

    mapping(uint256=>address) public drugBuyer;

    constructor(){
        owner = msg.sender;
    }

    //modifier
    modifier onlySupplyContract(){
        emit Debug(msg.sender);
        require(msg.sender == supplyContract, "NotAuthorized");
        _;
    }

    modifier validDrug(uint256 _drugId){
        require(_drugId > 0 && _drugId <= drugsCounter, "InvalidDrugId");
        _;
    }

    //events
    event StatusUpdated(address indexed updatedBy, DrugStatus status, uint256 drugId);
    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner, uint256 drugId);
    event DrugRegistered(address indexed manufacturer, address indexed currentOwner, uint256 drugId);
    event Debug(address owner);


    //getters
    function getDrug(uint256 _drugId) validDrug(_drugId) external view returns(Drug memory) {
        return drugs[_drugId];
    }
    function getRole(address _user) external view returns(Role){
        return roles[_user];
    }
    function getBatch(string memory _batchNumber) external view returns(bool){
        return isBatch[_batchNumber];
    }
    function getTransferHistory(uint256 _drugId) validDrug(_drugId) external view returns(TransferRecord[] memory){
        return transferHistory[_drugId];
    }
    function getStatusUpdateHistory(uint256 _drugId) validDrug(_drugId) external view returns(StatusUpdate[] memory){
        return drugStatusHistory[_drugId];
    }
    function getCurrentStatus(uint256 _drugId) external view validDrug(_drugId) returns(DrugStatus){
        return drugStatus[_drugId];
    }
    function getOwner(uint256 _drugId) external view validDrug(_drugId) returns(address){
        return drugs[_drugId].currentOwner;
    }

    function getDrugActive(uint256 _drugId) external view validDrug(_drugId) returns(bool){
        return drugs[_drugId].isActive;
    }
    function getExpireDate(uint256 _drugId) external view validDrug(_drugId) returns(uint256){
        return drugs[_drugId].expireDate;
    }
    function getDrugPrice(uint256 _drugId) external view validDrug(_drugId) returns(uint256){
        return drugPrice[_drugId];
    }

    function getBuyer(uint256 _drugId) external view returns(address){
        return drugBuyer[_drugId];
    }

    //setters

    function setSupplyContract(address _supplyContract) external{
        require(msg.sender == owner, "NotOwner");
        require(supplyContract == address(0), "AlreadySet");
        supplyContract = _supplyContract;
    }

    // function updateBalance(address _owner, uint256 _amount) internal{
    //     balances[_owner] += _amount;
    // }

    function addDrug(address _owner, string memory _name, string memory _batchNumber, uint256 _manufacturingDate, uint256 _expireDate, uint256 _quantity) external onlySupplyContract(){
        drugsCounter++;
        Drug memory newDrug = Drug({
            drugId: drugsCounter,
            name: _name,
            batchNumber: _batchNumber,
            manufacturingDate: _manufacturingDate,
            expireDate: _expireDate,
            quantity: _quantity,
            manufacturer: _owner,
            currentOwner: _owner,
            isActive: true
        });
        drugs[drugsCounter] = newDrug;
        drugStatus[drugsCounter] = DrugStatus.Manufactured;
        StatusUpdate memory newStatus = StatusUpdate({
            status: DrugStatus.Manufactured,
            updatedTime: block.timestamp,
            updatedBy: _owner
        });
        drugStatusHistory[drugsCounter].push(newStatus);
        isBatch[_batchNumber] = true;
        drugPrice[drugsCounter] = 0;
        emit DrugRegistered(_owner, _owner, drugsCounter);
    }

    function transferOwnership(uint256 _drugId, address _to, uint256 _amount) external onlySupplyContract() validDrug(_drugId){
        Drug storage drug = drugs[_drugId];
        address previousOwner = drug.currentOwner;
        transferHistory[_drugId].push(TransferRecord({
            from: drug.currentOwner,
            to: _to,
            price: _amount,
            transferTime: block.timestamp
        }));
        drug.currentOwner = _to;
        drugBuyer[_drugId] = address(0);
        // updateBalance(previousOwner, _amount);
        emit OwnershipTransferred(previousOwner, _to, _drugId);
    }

    function _updateStatus( uint256 _drugId, DrugStatus _status) private{
        Drug storage drug = drugs[_drugId];
        drugStatus[_drugId] = _status;
        drugStatusHistory[_drugId].push(StatusUpdate({
            status: _status,
            updatedTime: block.timestamp,
            updatedBy: drug.currentOwner
        }));
        emit StatusUpdated(drug.currentOwner, _status, _drugId);
    }

    function shipToDistributor(uint256 _drugId) external onlySupplyContract() validDrug(_drugId){
        require(drugStatus[_drugId] == DrugStatus.Manufactured, "CanNotPerformThisAction");
        _updateStatus(_drugId, DrugStatus.InTransitToDistributor);
    }
    function receivedAtDistributor(uint256 _drugId) external onlySupplyContract() validDrug(_drugId){
        require(drugStatus[_drugId] == DrugStatus.InTransitToDistributor, "CanNotReceive");
        _updateStatus(_drugId, DrugStatus.ReceivedByDistributor);
    }
    function shipToPharmacy(uint256 _drugId) external onlySupplyContract() validDrug(_drugId){
        require(drugStatus[_drugId] == DrugStatus.ReceivedByDistributor, "CanNotPerformThisAction");
        _updateStatus(_drugId, DrugStatus.InTransitToPharmacy);
    }
    function receivedAtPharmacy(uint256 _drugId) external onlySupplyContract() validDrug(_drugId){
        require(drugStatus[_drugId] == DrugStatus.InTransitToPharmacy, "CanNotPerformThisAction");
        _updateStatus(_drugId, DrugStatus.ReceivedByPharmacy);
    }
    function shipToHospital(uint256 _drugId) external onlySupplyContract() validDrug(_drugId){
        require(drugStatus[_drugId] == DrugStatus.ReceivedByPharmacy, "CanNotPerformThisAction");
        _updateStatus(_drugId, DrugStatus.DispensedToHospital);
    }
    function receivedAtHospital(uint256 _drugId) external onlySupplyContract() validDrug(_drugId){
        require(drugStatus[_drugId] == DrugStatus.DispensedToHospital, "CanNotPerformThisAction");
        _updateStatus(_drugId, DrugStatus.ReceivedByHospital);
    }
    function shipToPatient(uint256 _drugId) external onlySupplyContract() validDrug(_drugId){
        require(drugStatus[_drugId] == DrugStatus.ReceivedByHospital, "CanNotPerformThisAction");
        _updateStatus(_drugId, DrugStatus.DispensedToPatient);
    }
    function receivedByPatient(uint256 _drugId) external onlySupplyContract() validDrug(_drugId){
        require(drugStatus[_drugId] == DrugStatus.DispensedToPatient, "CanNotPerformThisAction");
        _updateStatus(_drugId, DrugStatus.Sold);
    }

    function setRole(address _user, Role _role) external onlySupplyContract(){
        roles[_user] = _role;
    }

    function markAsReturned(uint256 _drugId, address _regulator) external onlySupplyContract() validDrug(_drugId){
        require(drugStatus[_drugId] != DrugStatus.Recalled, "AlreadyRecalled");
        require(drugStatus[_drugId] != DrugStatus.Sold, "AlreadySoldToPatient");
        Drug storage drug = drugs[_drugId];
        drug.isActive = false;
        drugStatus[_drugId] = DrugStatus.Recalled;
        drugStatusHistory[_drugId].push(StatusUpdate({
            status: DrugStatus.Recalled,
            updatedTime: block.timestamp,
            updatedBy: _regulator
        }));
        emit StatusUpdated(_regulator, DrugStatus.Recalled, _drugId);
    }

    function updateDrugPrice(uint256 _drugId, uint256 _price) external onlySupplyContract() validDrug(_drugId){
        require(_price > 0, "InvalidPrice");
        require(drugBuyer[_drugId] == address(0), "InProcessBuying");
        require(drugStatus[_drugId] != DrugStatus.Sold, "AlreadySold");
        drugPrice[_drugId] = _price;
    }

    function setBuyer(uint256 _drugId, address _to) external onlySupplyContract() validDrug(_drugId){
        require(drugBuyer[_drugId] == address(0), "AlreadyBuyerPresent");
        drugBuyer[_drugId] = _to;
    }
}

contract DrugLogistic{
    PharmaStorage public pharmaStorage;
    address public owner;

    mapping(address=>uint256) public balances;

    //Events
    event DrugVerified(uint256 drugId);

    constructor(address _pharmaStorage){
        pharmaStorage = PharmaStorage(_pharmaStorage);
        owner = msg.sender;
    }

    receive() external payable{}

    //modifier

    modifier onlyManufacturer(){
        require(pharmaStorage.getRole(msg.sender) == PharmaStorage.Role.Manufacturer, "NotManufacturer");
        _;
    }
    modifier onlyDistributor(){
        require(pharmaStorage.getRole(msg.sender) == PharmaStorage.Role.Distributor, "NotDistributor");
        _;
    }
    modifier onlyPharmacy(){
        require(pharmaStorage.getRole(msg.sender) == PharmaStorage.Role.Pharmacy, "NotPharmacy");
        _;
    }

    modifier onlyHospital(){
        require(pharmaStorage.getRole(msg.sender) == PharmaStorage.Role.Hospital, "NotHospital");
        _;
    }

    modifier onlyRegulator(){
        require(pharmaStorage.getRole(msg.sender) == PharmaStorage.Role.Regulator, "NotRegulator");
        _;
    }
    modifier onlyPatient(){
        require(pharmaStorage.getRole(msg.sender) == PharmaStorage.Role.Patient, "NotPatient");
        _;
    }
    
    modifier onlyOwner(){
        require(msg.sender == owner, "onlyOwner");
        _;
    }

    modifier onlyValidDrug(uint256 _drugId) {
        PharmaStorage.Drug memory drug = pharmaStorage.getDrug(_drugId);
        require(drug.currentOwner == msg.sender, "NotOwner");
        require(drug.isActive, "DrugNotActive");
        require(block.timestamp < drug.expireDate, "DrugExpired");
        _;
    }

    modifier onlyValidDrugId(uint256 _drugId){
        pharmaStorage.getDrug(_drugId);
        _;
    }

    //balance functions
    function _updateBalance(address _owner, uint256 _amount) internal{
        balances[_owner] += _amount;
    }

    // assign roles

    function assignRoles(address _user, PharmaStorage.Role _role) public onlyOwner{
        require(pharmaStorage.getRole(_user) == PharmaStorage.Role.None, "AlreadyAssigned");
        pharmaStorage.setRole(_user, _role);
    }

    //Drug registration and details
    function registerDrug(string memory _name, string memory _batchNumber, uint256 _manufacturingDate, uint256 _expireDate, uint256 _quantity) public onlyManufacturer(){
        require(!pharmaStorage.getBatch(_batchNumber), "BatchAlreadyPresent");
        require(_manufacturingDate < _expireDate, "IncorrectExpireDate");
        require(_quantity > 0, "IncorrectQuantity");
        pharmaStorage.addDrug(msg.sender, _name, _batchNumber, _manufacturingDate, _expireDate, _quantity);
    }

    function drugDetails(uint256 _drugId) public view returns(PharmaStorage.Drug memory){
        return pharmaStorage.getDrug(_drugId);
    }

    //status update
    function shipToDistributor(uint256 _drugId, address _to) public onlyManufacturer() onlyValidDrug(_drugId){
        require(pharmaStorage.getRole(_to) == PharmaStorage.Role.Distributor, "ReceiverNotDistributor");
        pharmaStorage.setBuyer(_drugId, _to);
        pharmaStorage.shipToDistributor(_drugId);
    }
    function receivedAtDistributor(uint256 _drugId) payable public onlyDistributor() onlyValidDrugId(_drugId){
        require(pharmaStorage.getCurrentStatus(_drugId) == PharmaStorage.DrugStatus.InTransitToDistributor, "NotReceived");
        require(pharmaStorage.getDrugPrice(_drugId) == msg.value, "IncorrectPayament");
        require(pharmaStorage.getBuyer(_drugId) == msg.sender, "NotBuyer");
        _updateBalance(pharmaStorage.getOwner(_drugId), msg.value);
        pharmaStorage.transferOwnership(_drugId, msg.sender, msg.value);
        pharmaStorage.receivedAtDistributor(_drugId);
    }

    function shipToPharmacy(uint256 _drugId, address _to) public onlyDistributor() onlyValidDrug(_drugId){
        require(pharmaStorage.getRole(_to) == PharmaStorage.Role.Pharmacy, "ReceiverNotPharmacy");
        pharmaStorage.setBuyer(_drugId, _to);
        pharmaStorage.shipToPharmacy(_drugId);
    }

    function receivedAtPharmacy(uint256 _drugId) payable public onlyPharmacy() onlyValidDrugId(_drugId){
        require(pharmaStorage.getCurrentStatus(_drugId) == PharmaStorage.DrugStatus.InTransitToPharmacy, "NotReceived");
        require(pharmaStorage.getDrugPrice(_drugId) == msg.value, "IncorrectPayament");
        require(pharmaStorage.getBuyer(_drugId) == msg.sender, "NotBuyer");
        _updateBalance(pharmaStorage.getOwner(_drugId), msg.value);
        pharmaStorage.transferOwnership(_drugId, msg.sender, msg.value);
        pharmaStorage.receivedAtPharmacy(_drugId);
    }

    function shipToHospital(uint256 _drugId, address _to) public onlyPharmacy() onlyValidDrug(_drugId){
        require(pharmaStorage.getRole(_to) == PharmaStorage.Role.Hospital, "ReceiverNotHospital");
        pharmaStorage.setBuyer(_drugId, _to);
        pharmaStorage.shipToHospital(_drugId);
    }
    function receivedAtHospital(uint256 _drugId) payable public onlyHospital() onlyValidDrugId(_drugId){
        require(pharmaStorage.getCurrentStatus(_drugId) == PharmaStorage.DrugStatus.DispensedToHospital, "NotReceived");
        require(msg.value == pharmaStorage.getDrugPrice(_drugId), "IncorrectPayment");
        require(pharmaStorage.getBuyer(_drugId) == msg.sender, "NotBuyer");
        _updateBalance(pharmaStorage.getOwner(_drugId), msg.value);
        pharmaStorage.transferOwnership(_drugId, msg.sender, msg.value);
        pharmaStorage.receivedAtHospital(_drugId);
    }
    function shipToPatient(uint256 _drugId, address _to) public onlyHospital() onlyValidDrug(_drugId){
        require(pharmaStorage.getRole(_to) == PharmaStorage.Role.Patient, "ReceiverNotPatient");
        pharmaStorage.setBuyer(_drugId, _to);
        pharmaStorage.shipToPatient(_drugId);
    }
    function receivedByPatient(uint256 _drugId) payable public onlyPatient() onlyValidDrugId(_drugId){
        require(pharmaStorage.getCurrentStatus(_drugId) == PharmaStorage.DrugStatus.DispensedToPatient, "NotReceived");
        require(msg.value == pharmaStorage.getDrugPrice(_drugId), "IncorrectPayment");
        require(pharmaStorage.getBuyer(_drugId) == msg.sender, "NotBuyer");
        _updateBalance(pharmaStorage.getOwner(_drugId), msg.value);
        pharmaStorage.transferOwnership(_drugId, msg.sender, msg.value);
        pharmaStorage.receivedByPatient(_drugId);
    }

    //verify drug

    function verifyDrug(uint256 _drugId) public view returns(PharmaStorage.TransferRecord[] memory, PharmaStorage.StatusUpdate[] memory){
        return(pharmaStorage.getTransferHistory(_drugId), pharmaStorage.getStatusUpdateHistory(_drugId));

    }

    //regulator can deactivate the drug

    function recallDrug(uint256 _drugId) public onlyRegulator(){
        pharmaStorage.markAsReturned(_drugId, msg.sender);
    }

    function getCurrentStatus(uint256 _drugId) public view returns(PharmaStorage.DrugStatus status){
        status = pharmaStorage.getCurrentStatus(_drugId);
        return status;
    }

    function updateDrugPrice(uint256 _drugId, uint256 _price) public onlyValidDrug(_drugId){
        require(pharmaStorage.getRole(msg.sender) != PharmaStorage.Role.Patient, "NotAllowed");
        pharmaStorage.updateDrugPrice(_drugId, _price);
    }

    function withdraw() external{
        uint256 amount = balances[msg.sender];
        require(amount > 0, "NoBalance");
        balances[msg.sender] = 0;

        (bool success, ) = msg.sender.call{value: amount}("");
        require(success, "TransactionFailed");
    }

    function getDrugPrice(uint256 _drugId) external  view onlyValidDrugId(_drugId) returns(uint256){
        return pharmaStorage.getDrugPrice(_drugId);
    }

    function getRole(address _address) external view returns(PharmaStorage.Role){
        return pharmaStorage.getRole(_address);
    }
}