const {expect} = require("chai");

describe("DrugLogistic Contract", function(){
    let pharmaStorage;
    let drugLogistic;
    let owner;
    let otherAddress;
    let manufacturer;
    let distributor;
    let pharmacy;
    let hospital;
    let patient;

    this.beforeEach(async function(){
        [owner, otherAddress, manufacturer, distributor, pharmacy, hospital, patient] = await ethers.getSigners();
        const PharmaStorage = await ethers.getContractFactory("PharmaStorage");
        const DrugLogistic = await ethers.getContractFactory("DrugLogistic");

        pharmaStorage = await PharmaStorage.deploy();
        drugLogistic = await DrugLogistic.deploy(await pharmaStorage.getAddress());
        await pharmaStorage.setSupplyContract(await drugLogistic.getAddress());
    });
    describe("PharmaStorage constructor", function(){
        it("should set deployer as owner", async function(){
            expect(await pharmaStorage.owner()).to.equal(owner.address);
        });
    });
    describe("DrugLodistic constructor", function(){
        it("should set pharmaStorage", async function(){
            expect(await drugLogistic.pharmaStorage()).to.equal(await pharmaStorage.getAddress());
        });
    });
});