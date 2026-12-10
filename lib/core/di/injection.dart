import 'package:get_it/get_it.dart';

import '../../features/mobile_worker/data/data_source/worker_remote_data_source.dart';
import '../../features/mobile_worker/data/repo/mobile_worker_repository_impl.dart';
import '../../features/mobile_worker/domain/repo/mobile_worker_repository.dart';
import '../../features/mobile_worker/domain/usecases/connect_worker_use_case.dart';
import '../../features/mobile_worker/domain/usecases/disconnect_worker_use_case.dart';
import '../../features/mobile_worker/domain/usecases/hash_search_engine.dart';
import '../../features/mobile_worker/logic/mobile_worker_cubit.dart';
import '../networking/tcp_client.dart';

final getIt = GetIt.instance;

void configureDependencies() {
  if (getIt.isRegistered<TcpClient>()) return;

  getIt.registerLazySingleton<TcpClient>(() => TcpClient());
  getIt.registerLazySingleton<WorkerRemoteDataSource>(
    () => WorkerRemoteDataSourceImpl(getIt<TcpClient>()),
  );
  getIt.registerLazySingleton<MobileWorkerRepository>(
    () => MobileWorkerRepositoryImpl(getIt<WorkerRemoteDataSource>()),
  );
  getIt.registerFactory<ConnectWorkerUseCase>(
    () => ConnectWorkerUseCase(getIt<MobileWorkerRepository>()),
  );
  getIt.registerFactory<DisconnectWorkerUseCase>(
    () => DisconnectWorkerUseCase(getIt<MobileWorkerRepository>()),
  );
  getIt.registerFactory<HashSearchEngine>(() => HashSearchEngine());
  getIt.registerFactory<MobileWorkerCubit>(() => MobileWorkerCubit(
    connectWorker: getIt<ConnectWorkerUseCase>(),
    disconnectWorker: getIt<DisconnectWorkerUseCase>(),
    repository: getIt<MobileWorkerRepository>(),
    searchEngine: getIt<HashSearchEngine>(),
  ));
}
