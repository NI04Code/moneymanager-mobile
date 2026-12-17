import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moneymanager_mobile/core/database/app_database.dart';
import 'package:moneymanager_mobile/core/database/database_connection.dart';
import 'package:moneymanager_mobile/core/utils/id_generator.dart';
import 'package:moneymanager_mobile/features/investments/data/repositories/investment_repository_impl.dart';
import 'package:moneymanager_mobile/features/investments/domain/entities/asset.dart';

class _SeqIdGenerator implements IdGenerator {
  int _seq = 0;

  @override
  String nextId() => 'id-${++_seq}';
}

void main() {
  late AppDatabase db;
  late InvestmentRepositoryImpl repo;

  setUp(() async {
    db = AppDatabase(openInMemoryConnection());
    repo = InvestmentRepositoryImpl(db.investmentDao, _SeqIdGenerator());
    await db.select(db.assets).get();
  });

  tearDown(() async {
    await db.close();
  });

  test('updateAsset edits name and code while enforcing unique ticker',
      () async {
    final bbca = (await repo.createAsset(
      ticker: 'BBCA',
      name: 'Bank BCA',
      assetClass: AssetClass.stock,
      currency: 'IDR',
      priceSource: PriceSource.yahoo,
      initialPrice: Decimal.fromInt(9000),
    ))
        .valueOrNull!;

    await repo.createAsset(
      ticker: 'ADRO',
      name: 'Adaro Energy',
      assetClass: AssetClass.stock,
      currency: 'IDR',
      priceSource: PriceSource.yahoo,
    );

    // Same ticker, corrected description -> succeeds.
    final updatedDesc = await repo.updateAsset(
      assetId: bbca.id,
      ticker: 'bbca',
      name: 'Bank Central Asia',
    );
    expect(updatedDesc.isSuccess, isTrue);
    expect(updatedDesc.valueOrNull!.ticker, 'BBCA');
    expect(updatedDesc.valueOrNull!.name, 'Bank Central Asia');

    // Empty name -> rejected.
    final blank = await repo.updateAsset(
      assetId: bbca.id,
      ticker: 'BBCA',
      name: '   ',
    );
    expect(blank.isFailure, isTrue);

    // Conflicting code with ADRO -> rejected.
    final dup = await repo.updateAsset(
      assetId: bbca.id,
      ticker: 'adro',
      name: 'Duplicate Code',
    );
    expect(dup.isFailure, isTrue);
    expect(dup.failureOrNull!.message, contains('already exists'));
  });
}
